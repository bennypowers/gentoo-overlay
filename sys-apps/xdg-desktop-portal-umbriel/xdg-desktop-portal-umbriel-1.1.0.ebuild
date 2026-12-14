# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="XDG Desktop Portal backend for the Umbriel compositor"
HOMEPAGE="
	https://github.com/noctalia-dev/xdg-desktop-portal-umbriel
	https://noctalia.dev/
"
SRC_URI="https://github.com/noctalia-dev/xdg-desktop-portal-umbriel/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"
IUSE="+picker"

# gbm.pc ships with mesa's opengl; egl/gles2/wayland-egl serve the picker.
DEPEND="
	dev-cpp/sdbus-c++:=
	media-video/pipewire:=
	>=dev-libs/wayland-1.24
	x11-libs/libdrm
	media-libs/mesa[egl(+),gles2(+),opengl(+)]
	x11-libs/cairo
	dev-cpp/tomlplusplus
	dev-cpp/nlohmann_json
	dev-libs/glib:2
	picker? (
		media-libs/freetype
		media-libs/fontconfig
	)
"
RDEPEND="
	${DEPEND}
	sys-apps/xdg-desktop-portal
"
BDEPEND="
	>=dev-libs/wayland-protocols-1.39
	virtual/pkgconfig
"

src_configure() {
	local emesonargs=(
		-Dpicker=$(usex picker true false)
		-Dtests=false
	)
	meson_src_configure
}