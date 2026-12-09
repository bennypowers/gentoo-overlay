# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson xdg

DESCRIPTION="On-screen keyboard for Wayland"
HOMEPAGE="https://gitlab.gnome.org/World/Phosh/squeekboard"
SRC_URI="https://gitlab.gnome.org/World/Phosh/squeekboard/-/archive/v${PV}/${PN}-v${PV}.tar.gz"
S="${WORKDIR}/${PN}-v${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

# Fix build with rustc >= 1.98 (invalid_runtime_symbol_definitions lint on
# the extern "C" close() declaration). Squashes the two upstream fix commits
# into one patch; see
# https://gitlab.gnome.org/World/Phosh/squeekboard/-/merge_requests/714
PATCHES=(
	"${FILESDIR}/${P}-rustc-close-symbol.patch"
	# src/meson.build declares a gnome-desktop-3.0 dependency that no
	# source file uses; drop it to avoid dragging in gnome-desktop:3.
	"${FILESDIR}/${P}-drop-unused-gnome-desktop-dep.patch"
)

DEPEND="
	dev-libs/glib:2
	dev-libs/libbsd
	dev-libs/feedbackd
	dev-libs/wayland
	dev-libs/wayland-protocols
	x11-libs/gtk+:3[wayland]
	x11-libs/libxkbcommon
"
RDEPEND="
	${DEPEND}
	gnome-base/gsettings-desktop-schemas
"
BDEPEND="
	dev-build/meson
	dev-build/ninja
	dev-lang/rust
	dev-util/gdbus-codegen
	dev-util/glib-utils
	dev-util/wayland-scanner
"

src_prepare() {
	default

	# Meson drives cargo itself (via cargo.sh), so pre-populate an offline
	# registry cache instead of vendoring crates via SRC_URI. The exported
	# CARGO_HOME must survive into src_compile, where meson invokes cargo.
	export CARGO_HOME="${WORKDIR}/cargo_home"
	mkdir -p "${CARGO_HOME}" || die
	cargo fetch --locked --manifest-path "${S}/Cargo.toml" || die
}

src_configure() {
	meson_src_configure

	# Meson only generates Cargo.toml in the build dir; seed it with the
	# upstream lockfile so the offline cargo build resolves deterministically.
	cp "${S}/Cargo.lock" "${BUILD_DIR}/Cargo.lock" || die
}

src_compile() {
	CARGO_NET_OFFLINE=true meson_src_compile
}

pkg_postinst() {
	xdg_pkg_postinst
	glib-compile-schemas "${EPREFIX}"/usr/share/glib-2.0/schemas || die
}

pkg_postrm() {
	xdg_pkg_postrm
	glib-compile-schemas "${EPREFIX}"/usr/share/glib-2.0/schemas || die
}