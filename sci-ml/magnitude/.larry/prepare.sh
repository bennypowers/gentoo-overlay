#!/usr/bin/env bash
#
# Custom prepare script for magnitude.
# Builds the vendored dependency tarballs (bun workspace node_modules,
# cargo vendor, and the model planner bundle) and uploads them to the
# package-name GitHub release, so the ebuild's SRC_URI entries resolve.
#
# This file lives under .larry/ so it never ships to end users —
# it's an overlay-maintainer concern only.
#
# Prerequisites: bun, cargo, gh (authenticated), curl, xz
#
# Artifacts are named ${PN}-${PV}-* (not ${P}-*) so ebuild revisions share
# them, and are built reproducibly so re-running prepare never changes their
# bytes. Existing artifacts in DISTDIR are NOT regenerated: published
# distfiles must stay immutable — delete the file in DISTDIR to force a
# rebuild. Each artifact is checked independently.
#
# The planner bundle resolves catalog entries against huggingface.co, so it
# can only be built with network; the ebuild ships it and the catalog tool
# verifies and skips regeneration.

set -euo pipefail

DISTDIR="${DISTDIR:?DISTDIR not set}"
EBUILD="${EBUILD:?EBUILD not set}"
PV="${PV:?PV not set}"
PN="${PN:?PN not set}"

# Reproducible tar flags: same input always yields the same tarball, so
# re-running prepare does not invalidate the Manifest or clobber the
# uploaded release asset with different bytes.
TAR_FLAGS=(--sort=name --mtime='@0' --owner=0 --group=0 --numeric-owner -cJf)

BASE="${PN}-${PV}"
NPM_DEPS="${BASE}-npm-deps.tar.xz"
CARGO_DEPS="${BASE}-cargo-deps.tar.xz"
PLANNER_BUNDLE="${BASE}-planner-bundle.bundle"

NEED_NPM=0
NEED_CARGO=0
NEED_BUNDLE=0
[ -f "$DISTDIR/$NPM_DEPS" ] || NEED_NPM=1
[ -f "$DISTDIR/$CARGO_DEPS" ] || NEED_CARGO=1
[ -f "$DISTDIR/$PLANNER_BUNDLE" ] || NEED_BUNDLE=1

if [ "$NEED_NPM$NEED_CARGO$NEED_BUNDLE" = "000" ]; then
    echo ">>> magnitude: artifacts for ${BASE} already in DISTDIR, skipping regeneration"
    exit 0
fi

echo ">>> magnitude: preparing missing artifacts for ${BASE} (npm=$NEED_NPM cargo=$NEED_CARGO bundle=$NEED_BUNDLE)..."

WORK=$(mktemp -d /tmp/prepare-magnitude-XXXXXX)
trap 'rm -rf "$WORK"' EXIT

SRC_DIR=""
download_source() {
    [ -n "$SRC_DIR" ] && return 0
    local tag="@magnitudedev/cli@${PV}"
    curl -sL "https://github.com/magnitudedev/magnitude/archive/refs/tags/${tag}.tar.gz" \
        | tar xzf - -C "$WORK"
    SRC_DIR="$WORK/magnitude--magnitudedev-cli-${PV}"
    if [ ! -d "$SRC_DIR" ]; then
        echo ">>> magnitude: ERROR: source directory not found" >&2
        exit 1
    fi
}

# ── 1. Bun workspace node_modules ──────────────────────────────────────────

if [ "$NEED_NPM" = 1 ]; then
    echo ">>> magnitude: creating ${NPM_DEPS}..."
    download_source
    (
        cd "$SRC_DIR"
        bun install --frozen-lockfile
    )
    tar "${TAR_FLAGS[@]}" "$DISTDIR/$NPM_DEPS" \
        -C "$SRC_DIR" node_modules
fi

# ── 2. Cargo vendor ────────────────────────────────────────────────────────

if [ "$NEED_CARGO" = 1 ]; then
    echo ">>> magnitude: creating ${CARGO_DEPS}..."
    download_source
    (
        cd "$SRC_DIR/inference"
        export CARGO_HOME="$WORK/cargo-home"
        cargo vendor --locked --quiet "$WORK/vendor"
    )
    tar "${TAR_FLAGS[@]}" "$DISTDIR/$CARGO_DEPS" \
        -C "$WORK" vendor
fi

# ── 3. Model planner bundle ────────────────────────────────────────────────
# Needs network: resolves every catalog entry against huggingface.co.

if [ "$NEED_BUNDLE" = 1 ]; then
    echo ">>> magnitude: creating ${PLANNER_BUNDLE}..."
    download_source
    (
        cd "$SRC_DIR/inference"
        export CARGO_HOME="$WORK/cargo-home-bundle"
        mkdir -p "$WORK/no-models" "$WORK/cache"
        cargo run --release --locked \
            -p magnitude-service-catalog-tool -- \
            build-bundle \
            --output "$WORK/planner-bundle.bundle" \
            --model-store "$WORK/no-models" \
            --cache-root "$WORK/cache"
    )
    mv "$WORK/planner-bundle.bundle" "$DISTDIR/$PLANNER_BUNDLE"
fi

# ── Upload to GitHub release ───────────────────────────────────────────────
# The release is tagged with the package name so the tarballs are reusable
# across ebuild revisions.

GH_REPO="bennypowers/gentoo-overlay"
TAG_NAME="magnitude"

if ! gh release view "$TAG_NAME" --repo "$GH_REPO" >/dev/null 2>&1; then
    echo ">>> magnitude: creating release $TAG_NAME..."
    gh release create "$TAG_NAME" --repo "$GH_REPO" --title "magnitude deps" \
        --notes "npm, cargo, and planner-bundle build inputs" >/dev/null
fi

for asset in "$NPM_DEPS" "$CARGO_DEPS" "$PLANNER_BUNDLE"; do
    if [ -f "$DISTDIR/$asset" ]; then
        echo ">>> magnitude: uploading $asset..."
        gh release upload "$TAG_NAME" "$DISTDIR/$asset" --repo "$GH_REPO" --clobber
    fi
done

echo ">>> magnitude: done"