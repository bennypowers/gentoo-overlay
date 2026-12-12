# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Minimal on-screen keyboard for Wayland compositors"
HOMEPAGE="https://github.com/jjsullivan5196/wvkbd"
SRC_URI="https://github.com/jjsullivan5196/wvkbd/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/${PN}-${PV}"

# Most of the code is GPL-3; os-compatibility.{c,h} are MIT/X (Wayland project).
LICENSE="GPL-3 MIT"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

DEPEND="
	dev-libs/wayland
	x11-libs/cairo
	x11-libs/libxkbcommon
	x11-libs/pango
"
RDEPEND="${DEPEND}"
BDEPEND="
	app-text/scdoc
	dev-util/wayland-scanner
	virtual/pkgconfig
"

src_compile() {
	# The Makefile builds one layout per invocation; produce both binaries.
	local layout
	for layout in deskintl mobintl; do
		emake LAYOUT="${layout}" || die
	done
}

src_install() {
	local layout
	for layout in deskintl mobintl; do
		dobin "wvkbd-${layout}"
	done

	# The man source carries a VERSION placeholder that upstream's install
	# target substitutes after running scdoc.
	scdoc < wvkbd.1.scd > "${T}"/wvkbd.1 || die
	sed -i "s/VERSION/${PV}/g" "${T}"/wvkbd.1 || die
	doman "${T}"/wvkbd.1
}