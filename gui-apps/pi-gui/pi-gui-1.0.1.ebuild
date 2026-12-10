# Copyright 2026 Benny Powers
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop

# The Electron runtime the app is built and tested against; electron-builder.yml
# upstream pins the same version.
ELECTRON_PV="37.10.3"

DESCRIPTION="Codex-style desktop shell for the pi coding agent"
HOMEPAGE="https://github.com/minghinmatthewlam/pi-gui"
SRC_URI="
	https://github.com/minghinmatthewlam/pi-gui/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	https://github.com/bennypowers/gentoo-overlay/releases/download/pi-gui/${PN}-${PV}-build-deps.tar.xz
	https://github.com/bennypowers/gentoo-overlay/releases/download/pi-gui/${PN}-${PV}-runtime-deps.tar.xz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"

# Prebuilt NAPI/native binaries ship inside the vendored and deployed trees;
# they load in any runtime, so portage must not strip or audit them.
RESTRICT="strip"
QA_PREBUILT="
	usr/lib64/${PN}/node_modules/esbuild/bin/esbuild
	usr/lib64/${PN}/node_modules/@esbuild/linux-x64/bin/esbuild
	usr/lib64/${PN}/node_modules/@earendil-works/pi-tui/native/linux/prebuilds/linux-*/linux-platform-x11.node
	usr/lib64/${PN}/node_modules/node-pty/build/Release/pty.node
"

RDEPEND="
	~dev-util/electron-bin-${ELECTRON_PV}
	x11-libs/gtk+:3
	x11-libs/libnotify
	x11-libs/libXScrnSaver
	x11-libs/libXtst
	x11-libs/libxcb
	dev-libs/nss
	app-accessibility/at-spi2-core
	app-crypt/libsecret
	media-libs/mesa
	sys-apps/util-linux
	x11-misc/xdg-utils
"
BDEPEND=">=net-libs/nodejs-22"

src_prepare() {
	default

	# Vendored node_modules from a frozen-lockfile pnpm install, pruned of
	# packaging/website/video tooling the desktop build does not touch.
	tar -xf "${DISTDIR}/${PN}-${PV}-build-deps.tar.xz" -C "${S}" || die
}

src_compile() {
	cd "${S}" || die

	# The vendored pnpm CLI runs the upstream workspace build offline:
	# tsc for the shared packages, then electron-vite for main/preload/renderer.
	# The electron binary is never launched here.
	node node_modules/pnpm/bin/pnpm.cjs --filter @pi-gui/desktop run build || die
}

src_install() {
	# The production tree from `pnpm deploy --legacy`: package.json with
	# main pointing at out/main/main.js, the resolved node_modules, and the
	# app's own files.
	tar -xf "${DISTDIR}/${PN}-${PV}-runtime-deps.tar.xz" -C "${WORKDIR}" || die
	mv "${WORKDIR}/${PN}-${PV}-runtime" "${WORKDIR}/${PN}" || die

	# The compiled app from src_compile.
	cp -a "${S}/apps/desktop/out" "${WORKDIR}/${PN}/out" || die

	insinto "/usr/$(get_libdir)"
	doins -r "${WORKDIR}/${PN}"

	# doins drops the exec bit; esbuild is spawned as a subprocess.
	exeinto "/usr/$(get_libdir)/${PN}/node_modules/@esbuild/linux-x64/bin"
	doexe "${WORKDIR}/${PN}/node_modules/@esbuild/linux-x64/bin/esbuild"
	exeinto "/usr/$(get_libdir)/${PN}/node_modules/esbuild/bin"
	doexe "${WORKDIR}/${PN}/node_modules/esbuild/bin/esbuild"

	# amd64-only package: the arm64 pi-tui prebuild is dead weight and its
	# soname scan is unresolvable on this arch.
	rm -rf "${D}/usr/$(get_libdir)/${PN}/node_modules/@earendil-works/pi-tui/native/linux/prebuilds/linux-arm64" || die

	exeinto /usr/bin
	cat > "${T}/${PN}" <<-EOF || die
		#!/bin/sh
		exec "${EPREFIX}/usr/$(get_libdir)/electron-bin/electron" \\
			"${EPREFIX}/usr/$(get_libdir)/${PN}" "\$@"
	EOF
	newexe "${T}/${PN}" "${PN}"

	# doicon derives the icon name from the file name; upstream ships icon.png.
	cp "${S}/apps/desktop/resources/icon.png" "${T}/pi-gui.png" || die
	doicon -s 512 "${T}/pi-gui.png"

	cat > "${T}/${PN}.desktop" <<-EOF || die
		[Desktop Entry]
		Type=Application
		Name=${PN}
		Comment=A native desktop interface for pi coding agent sessions, workspaces, and tools
		Exec=${PN} %U
		Icon=${PN}
		Terminal=false
		Categories=Development;
		StartupWMClass=${PN}
	EOF
	domenu "${T}/${PN}.desktop"
}

pkg_postinst() {
	elog "pi-gui is a desktop shell around the pi coding agent; sessions, models,"
	elog "auth, and tools run through the bundled @earendil-works/pi-coding-agent."
	elog "Anything set up with the pi CLI (~/.pi) carries over."
}
