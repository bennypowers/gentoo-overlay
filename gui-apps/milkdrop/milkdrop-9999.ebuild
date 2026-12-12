# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake git-r3 xdg

DESCRIPTION="MilkDrop-compatible music visualizer: projectM presets under a GTK4/libadwaita shell"
HOMEPAGE="https://github.com/bennypowers/milkdrop"
EGIT_REPO_URI="https://github.com/bennypowers/milkdrop.git"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS=""

IUSE="test"
RESTRICT="!test? ( test )"

# milkdrop tracks projectM git master (it needs commits not yet in a
# release), so depend on the live libprojectm. Once a projectM 4.x
# release contains them, relax this to the slot-4 release version.
#
# libprojectm MUST be built with GLES support (the gles2-only USE on
# Gentoo): milkdrop renders through a GLES context - its blit shaders
# are "#version 300 es" - and a desktop-GL libprojectM build rejects
# that context at projectm_create() time ("Wrong API: GLES"). ES is
# a hard requirement, not a variant, but portage cannot express
# "dependency must have USE X", so it lives in package.use:
#
#   media-libs/libprojectm gles2-only
RDEPEND="
	=media-libs/libprojectm-9999:4=
	gui-libs/gtk:4=
	gui-libs/libadwaita:1=
	media-video/pipewire
	virtual/opengl
	x11-libs/gdk-pixbuf:2=
"
DEPEND="${RDEPEND}"
BDEPEND="
	dev-libs/glib
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DMILKDROP_TESTS=$(usex test)
	)
	cmake_src_configure
}