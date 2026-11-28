#!/usr/bin/env bash
#
# Custom prepare script for ladybird.
#
# Ladybird inherits cargo, so larry auto-detects it as a "cargo" package and
# would run the built-in cargo pipeline: download Cargo.lock from tag v${PV}
# and fetch every crate individually. That is wrong for this ebuild for two
# reasons:
#   1. Ladybird tags releases without a leading v (2026.48.0, not
#      v2026.48.0), so the v${PV} lookup fails.
#   2. The Rust crates are vendored into a single tarball
#      (${P}-crates.tar.xz, cargo_home/gentoo layout) hosted on the overlay's
#      GitHub release, not listed as individual distfiles.
#
# This script is a no-op: it exists only to override larry's type detection.
# After it runs, larry performs the standard manifest step, which fetches the
# crate tarball (and the rest of SRC_URI) and generates the Manifest.
#
# This file lives under .larry/ so it never ships to end users.

set -euo pipefail

echo ">>> ladybird: vendored crate tarball in use; nothing to prepare."
