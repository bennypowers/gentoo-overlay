# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="A Wayland compositor built on wlroots"
HOMEPAGE="
	https://github.com/noctalia-dev/umbriel
	https://docs.noctalia.dev/umbriel/
"
SRC_URI="https://github.com/noctalia-dev/umbriel/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"
IUSE="jemalloc lcms2 screencast"

# umbrielfx compiles against wlroots' private struct layouts, so wlroots is
# pinned to the 0.20 series.
DEPEND="
	>=gui-libs/wlroots-0.20.1:0.20=[session,libinput,X(+)]
	>=dev-libs/wayland-1.24
	>=dev-libs/libinput-1.29
	>=dev-libs/libei-1.3
	virtual/libudev
	>=x11-libs/libxkbcommon-1.10.0
	>=x11-libs/pixman-0.43.0
	>=x11-libs/libdrm-2.4.129
	>=media-libs/libdisplay-info-0.3
	x11-libs/cairo
	x11-libs/pango
	x11-libs/libxcb
	x11-libs/xcb-util-wm
	dev-cpp/tomlplusplus
	dev-cpp/nlohmann_json
	media-libs/libglvnd
	media-libs/mesa[egl(+),gles2(+)]
	jemalloc? ( dev-libs/jemalloc )
	lcms2? ( media-libs/lcms:2= )
"
RDEPEND="
	${DEPEND}
	x11-base/xwayland
	screencast? ( sys-apps/xdg-desktop-portal-umbriel )
"
BDEPEND="
	>=dev-libs/wayland-protocols-1.47
	>=dev-build/meson-1.3
	dev-build/ninja
	virtual/pkgconfig
"

src_configure() {
	local emesonargs=(
		$(meson_feature jemalloc)
		$(meson_feature lcms2)
		-Dtests=disabled
	)
	meson_src_configure
}

src_install() {
	meson_src_install

	# Meson does not install shell completions; generate them from the
	# built binary as a packaging step.
	local umbriel="${ED}/usr/bin/umbriel"
	"${umbriel}" completions bash > umbriel.bash || die
	insinto /usr/share/bash-completion/completions
	newins umbriel.bash umbriel
	"${umbriel}" completions zsh > _umbriel || die
	insinto /usr/share/zsh/site-functions
	doins _umbriel
	"${umbriel}" completions fish > umbriel.fish || die
	insinto /usr/share/fish/vendor_completions.d
	doins umbriel.fish
}