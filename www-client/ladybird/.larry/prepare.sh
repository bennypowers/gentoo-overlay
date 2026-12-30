#!/usr/bin/env bash
#
# Custom prepare script for ladybird.
#
# Ladybird inherits cargo, so larry would auto-detect it as a "cargo" package
# and run the built-in cargo pipeline (download Cargo.lock from tag v${PV},
# fetch every crate individually). That is wrong for this ebuild: Ladybird
# tags releases without a leading v, and the Rust crates are vendored into a
# single tarball (${P}-crates.tar.xz, cargo_home/gentoo layout) hosted on the
# overlay's GitHub release.
#
# This script makes the bump turn-key. It runs with EBUILD, PN, PV, P,
# CATEGORY, DISTDIR set (plus a sandbox TMPDIR) and:
#
#   1. Re-derives LLVM_LIBC_PV (llvm-project commit pin) and WUFFS_PV from
#      the release tag's vcpkg overlay-ports, rewriting the ebuild lines
#      only when the tag moved them.
#   2. Ensures the ${P}-crates.tar.xz release asset exists: revision bumps
#      reuse the same vendored set under a new name, version bumps re-vendor
#      from the tag's Cargo.lock.
#   3. On an llvm-libc pin change, rebuilds and uploads the headers tarball
#      to the ladybird-llvm-libc-<sha7> release.
#
# No PATCHES remain (mimalloc was dropped upstream in 2026.53.0 for its own
# LibAllocator); larry dry-runs any future PATCHES against the primary source
# after this script (its Prefetch step). The config-only patches were pinned
# as *-2026.51.0.patch and are inlined in src_prepare() from 2026.51.1 on, so
# they need no per-bump handling either. The tag — not a commit — is the
# identity: this is a tagged-alpha ebuild, not a nightly.
#
# Idempotent: rewrites lines only on change, uploads only missing assets.
# Any failure exits non-zero and larry rolls the ebuild back.
#
# This file lives under .larry/ so it never ships to end users.

set -euo pipefail

die() { echo ">>> ladybird: $*" >&2; exit 1; }

# The upstream tag: PV minus the trailing -rN revision (anchored — package
# names with -r inside are not a concern here, the revision suffix is).
TAG="${PV%-r[0-9]*}"
[[ "$TAG" =~ ^[0-9]+\.[0-9.]+$ ]] || die "cannot derive a tag from PV=$PV"

# Overlay GitHub repo (owner/repo) from the git remote, for gh release calls.
pkg_dir=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
# larry passes EBUILD relative to the repo root, but cwd may differ; anchor it.
[[ "$EBUILD" = /* ]] || EBUILD="$pkg_dir/$(basename "$EBUILD")"
repo_url=$(git -C "$pkg_dir" remote get-url origin) \
	|| die "cannot read git remote origin"
REPO=$(printf '%s\n' "$repo_url" | sed -E 's#^git@[^:]+:##; s#^https?://[^/]+/##; s#\.git$##')
[[ "$REPO" == */* ]] || die "cannot parse owner/repo from remote $repo_url"

raw() { curl -fsSL "https://raw.githubusercontent.com/LadybirdBrowser/ladybird/${TAG}/$1"; }

rewrite_line() { # var new_value — rewrite VAR="..." in the ebuild on change
	local var="$1" new="$2" cur
	cur=$(sed -n "s/^${var}=\"//p" "$EBUILD" | head -1 | sed 's/"$//')
	[[ "$cur" != "" ]] || die "$var= line not found in $EBUILD"
	if [[ "$cur" != "$new" ]]; then
		sed -i "s|^${var}=\".*\"|${var}=\"${new}\"|" "$EBUILD"
		echo ">>> $var: $cur -> $new (tag ${TAG})"
	fi
}

# --- 1. Re-derive pins from the tag's vcpkg overlay-ports -----------------

llvm_pin=$(raw "Meta/CMake/vcpkg/overlay-ports/llvm-libc/vcpkg.json" | jq -r '.["version-string"]')
[[ "$llvm_pin" =~ ^[0-9a-f]{40}$ ]] || die "unexpected llvm-libc pin: $llvm_pin"
rewrite_line LLVM_LIBC_PV "$llvm_pin"

wuffs_pin=$(raw "Meta/CMake/vcpkg/overlay-ports/wuffs/vcpkg.json" | jq -r .version)
[[ "$wuffs_pin" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "unexpected wuffs pin: $wuffs_pin"
rewrite_line WUFFS_PV "$wuffs_pin"

# --- 2. Ensure the ${P}-crates.tar.xz release asset ------------------------

asset_exists() { # release_name asset_name
	gh release view "$1" --repo "$REPO" --json assets --jq '.assets[].name' 2>/dev/null \
		| grep -qx "$2"
}

if ! asset_exists "$PN" "${P}-crates.tar.xz"; then
	echo ">>> ${P}-crates.tar.xz missing from release $PN — vendoring from tag ${TAG}"

	# Primary source tarball: reuse the DISTDIR copy when present (larry has
	# fetched it for a previous run), otherwise download the tag archive.
	tag_tarball="$DISTDIR/${P}.tar.gz"
	if [[ ! -f "$tag_tarball" ]]; then
		tag_tarball="$TMPDIR/ladybird-${TAG}.tar.gz"
		curl -fsSL "https://github.com/LadybirdBrowser/ladybird/archive/refs/tags/${TAG}.tar.gz" \
			-o "$tag_tarball" || die "fetch tag tarball failed"
	fi

	rm -rf "$TMPDIR/src" "$TMPDIR/pack"
	mkdir -p "$TMPDIR/src"
	tar xzf "$tag_tarball" -C "$TMPDIR/src"
	workspace="$TMPDIR/src/ladybird-${TAG}"
	[[ -f "$workspace/Cargo.lock" ]] || die "no Cargo.lock in $workspace"

	# cargo vendor layout: <dest>/<crate>-<ver>/... — the tarball's single
	# root is cargo_home/gentoo, matching the cargo eclass vendor dir.
	# The destination is the positional [path] argument: --destination is not
	# accepted by the vendor subcommand (cargo 1.98 usage: vendor [path]).
	mkdir -p "$TMPDIR/pack/cargo_home"
	(cd "$workspace" && cargo vendor --locked "$TMPDIR/pack/cargo_home/gentoo") \
		|| die "cargo vendor failed"

	tar cJf "$TMPDIR/${P}-crates.tar.xz" -C "$TMPDIR/pack" cargo_home
	gh release upload "$PN" "$TMPDIR/${P}-crates.tar.xz" --repo "$REPO" --clobber \
		|| die "upload ${P}-crates.tar.xz failed"
	echo ">>> uploaded ${P}-crates.tar.xz"
fi

# --- 3. llvm-libc headers tarball (only when the pin moved) ----------------

if ! asset_exists "ladybird-llvm-libc-${llvm_pin:0:7}" \
		"llvm-libc-${llvm_pin}-headers.tar.xz"; then
	echo ">>> llvm-libc pin ${llvm_pin:0:7} has no headers asset — building"

	rm -rf "$TMPDIR/llvm" "$TMPDIR/repack"
	mkdir -p "$TMPDIR/llvm" "$TMPDIR/repack/llvm-libc"
	curl -fsSL "https://github.com/llvm/llvm-project/archive/${llvm_pin}.tar.gz" \
		-o "$TMPDIR/llvm-project.tar.gz" || die "fetch llvm-project failed"
	# The headers tarball is exactly the libc/ tree of the pinned commit,
	# rooted at llvm-libc/ (hdr/, include/, shared/, src/).
	tar xzf "$TMPDIR/llvm-project.tar.gz" -C "$TMPDIR/llvm" \
		"llvm-project-${llvm_pin}/libc" || die "extract llvm libc failed"
	cp -a "$TMPDIR/llvm/llvm-project-${llvm_pin}/libc/." "$TMPDIR/repack/llvm-libc/"
	tar cJf "$TMPDIR/llvm-libc-${llvm_pin}-headers.tar.xz" \
		-C "$TMPDIR/repack" llvm-libc

	release="ladybird-llvm-libc-${llvm_pin:0:7}"
	if ! gh release view "$release" --repo "$REPO" >/dev/null 2>&1; then
		gh release create "$release" --repo "$REPO" \
			--title "llvm-libc headers (commit ${llvm_pin:0:7}) for www-client/ladybird" \
			--notes "Header tree of llvm-project commit ${llvm_pin} (libc/), pinned by Ladybird tag ${TAG}."
	fi
	gh release upload "$release" "$TMPDIR/llvm-libc-${llvm_pin}-headers.tar.xz" \
		--repo "$REPO" --clobber || die "upload llvm-libc headers failed"
	echo ">>> uploaded llvm-libc-${llvm_pin}-headers.tar.xz"
fi

echo ">>> ladybird: prepare done (tag ${TAG}); larry now dry-runs the patches and manifests."
