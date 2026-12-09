# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson udev xdg

DESCRIPTION="Resizable virtual keyboard for Linux with Wayland support (Vboard+ fork)"
HOMEPAGE="https://github.com/whitegeraph/vboard-plus"
SRC_URI="https://github.com/whitegeraph/vboard-plus/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/${P}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="~amd64"
IUSE="+layershell"

# dev-python/evdev provides the uinput backend (python-uinput is not packaged);
# the application itself reads Hunspell dictionaries directly, so no
# app-text/hunspell runtime dependency is needed (only dictionary data).
RDEPEND="
	dev-libs/libayatana-appindicator
	dev-python/evdev
	dev-python/pygobject:3
	layershell? ( gui-libs/gtk-layer-shell[introspection] )
	x11-libs/gtk+:3[introspection]
"
DEPEND=""
BDEPEND="
	dev-build/meson
	dev-build/ninja
"

src_prepare() {
	default

	if use layershell; then
		# Run as a wlr-layer-shell surface with keyboard interactivity
		# disabled; the patch no-ops on X11/Xwayland at runtime anyway.
		eapply "${FILESDIR}/${PF}-layer-shell.patch" || die
	fi
}

src_install() {
	meson_src_install

	# Upstream ships a udev rule granting the input group access to
	# /dev/uinput; install it through the package manager instead of
	# letting the upstream post-install scripts touch /etc.
	insinto /lib/udev/rules.d
	doins udev/70-vboard-plus-uinput.rules
}

pkg_postinst() {
	udev_reload
	xdg_pkg_postinst

	if [[ -z ${REPLACING_VERSIONS} ]]; then
		elog "Vboard+ injects keys through /dev/uinput."
		elog "Make sure the uinput kernel module is loaded:"
		elog "  # modprobe uinput"
		elog "To load it automatically at boot, add 'uinput' to"
		elog "/etc/modules-load.d/uinput.conf."
	fi
}

pkg_postrm() {
	udev_reload
}