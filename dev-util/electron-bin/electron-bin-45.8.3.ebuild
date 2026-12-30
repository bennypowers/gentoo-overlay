# Copyright 2026 Benny Powers
# Distributed under the terms of the GNU General Public License v2

EAPI=8

MY_PV="${PV}"

DESCRIPTION="Prebuilt Electron runtime for desktop applications"
HOMEPAGE="https://www.electronjs.org/"
SRC_URI="https://github.com/electron/electron/releases/download/v${MY_PV}/electron-v${MY_PV}-linux-x64.zip"

LICENSE="MIT"
SLOT="37"
KEYWORDS="~amd64"

# Upstream ships prebuilt Electron/Chromium binaries; portage must not strip
# or audit them.
RESTRICT="strip binchecks"
QA_PREBUILT="*"

S="${WORKDIR}"

src_install() {
	insinto "/usr/$(get_libdir)/electron-bin"
	doins -r .

	# doins drops the exec bit; the runtime and its helpers must stay executable.
	exeinto "/usr/$(get_libdir)/electron-bin"
	doexe electron chrome-sandbox chrome_crashpad_handler

	dosym "../$(get_libdir)/electron-bin/electron" /usr/bin/electron
}

pkg_postinst() {
	elog "The Chromium sandbox helper (chrome-sandbox) is not setuid root."
	elog "Electron falls back to the user-namespace sandbox, which requires"
	elog "CONFIG_USER_NS=y and unprivileged user namespaces to be permitted."
	elog "If applications fail to start with a sandbox error, run them with"
	elog "--no-sandbox or configure user namespaces."
}