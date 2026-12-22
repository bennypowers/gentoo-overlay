# Copyright 2026 Benny Powers
# Distributed under the terms of the GNU General Public License v2

EAPI=8

MY_NPM_SCOPE="@earendil-works"
MY_WEBUI_NPM_NAME="pi-web-ui"
MY_WEBUI_P="${MY_WEBUI_NPM_NAME}-0.75.3"

DESCRIPTION="AI coding agent CLI with interactive TUI, tool calling, and session management"
HOMEPAGE="https://pi.dev https://github.com/earendil-works/pi"
SRC_URI="
	https://registry.npmjs.org/${MY_NPM_SCOPE}/${PN}/-/${P}.tgz -> ${P}.tgz
	https://github.com/bennypowers/gentoo-overlay/releases/download/pi-coding-agent/${P}-deps.tar.xz
	webui? ( https://registry.npmjs.org/${MY_NPM_SCOPE}/${MY_WEBUI_NPM_NAME}/-/${MY_WEBUI_P}.tgz -> ${MY_WEBUI_P}.tgz
		https://github.com/bennypowers/gentoo-overlay/releases/download/pi-coding-agent/${MY_WEBUI_P}-deps.tar.xz )
"
S="${WORKDIR}"

# NOTE: to generate the dependency tarball:
#       npm --cache ./npm-cache install $(portageq envvar DISTDIR)/${P}.tgz
#       tar -caf ${P}-deps.tar.xz npm-cache

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"

IUSE="webui"

RDEPEND=">=net-libs/nodejs-22"
BDEPEND=">=net-libs/nodejs-22[npm]"

# webui installs @earendil-works/pi-web-ui for web component chat interfaces

src_unpack() {
	cd "${T}" || die "Could not cd to temporary directory"
	unpack ${P}-deps.tar.xz
	if use webui; then
		unpack ${MY_WEBUI_P}-deps.tar.xz
	fi
}

src_install() {
	npm \
		--offline \
		--verbose \
		--progress false \
		--foreground-scripts \
		--global \
		--prefix "${ED}"/usr \
		--cache "${T}"/npm-cache \
		install "${DISTDIR}"/${P}.tgz || die "npm install failed"

	# Install optional web components when webui flag is enabled
	if use webui; then
		npm \
			--offline \
			--verbose \
			--progress false \
			--foreground-scripts \
			--global \
			--prefix "${ED}"/usr \
			--cache "${T}"/npm-cache \
			install "${DISTDIR}"/${MY_WEBUI_P}.tgz || die "npm install web-ui failed"
	fi

	# Downstream XDG patches (see files/):
	#   0001-xdg-base-dirs.patch   — agent dir defaults to $XDG_CONFIG_HOME/pi/agent,
	#     sessions/auth to $XDG_STATE_HOME/pi, debug log to $XDG_CACHE_HOME/pi,
	#     with legacy ~/.pi/agent fallback; win32/darwin mappings included.
	#   0002-state-json-split.patch — machine-written settings keys (deviceId,
	#     trackingId, changelog acks, hideThinkingBlock, radiusIntroShown) move to
	#     state.json instead of settings.json (upstream #12158).
	#   0003-xdg-dirs-api.patch    — additive public API: getConfigDir/getStateDir/
	#     getCacheDir/getDataDir in repo style (per-call string getters, XDG +
	#     win32/darwin mappings) for extensions to stop hardcoding dirs.
	# Upstream stance on layout: #2870 (keep ~/.pi, use PI_CODING_AGENT_DIR).
	local bundle_chunks="${ED}"/usr/$(get_libdir)/node_modules/${MY_NPM_SCOPE}/${PN}/dist/bundle/chunks
	pushd "${bundle_chunks}" >/dev/null || die "cd to bundle chunks failed"
	eapply "${FILESDIR}"/0001-xdg-base-dirs.patch || die "0001 patch failed (upstream minification changed?)"
	eapply "${FILESDIR}"/0002-state-json-split.patch || die "0002 patch failed (upstream minification changed?)"
	popd >/dev/null

	local pkg_dir="${ED}"/usr/$(get_libdir)/node_modules/${MY_NPM_SCOPE}/${PN}
	pushd "${pkg_dir}" >/dev/null || die "cd to package dir failed"
	eapply "${FILESDIR}"/0003-xdg-dirs-api.patch || die "0003 patch failed (upstream exports changed?)"
	popd >/dev/null

	# Ship the XDG migration skill system-wide. Pi discovers skills from user/project
	# dirs, so users symlink or copy from here into their skills dir.
	insinto /usr/share/pi/skills/migrate-xdg
	doins "${FILESDIR}"/upstream/migrate-xdg/SKILL.md

	cd "${ED}"/usr/$(get_libdir)/node_modules/${MY_NPM_SCOPE}/${PN} || die "cd failed"
	einstalldocs
}

pkg_postinst() {
	einfo "The XDG migration skill is installed at ${EPREFIX}/usr/share/pi/skills/migrate-xdg."
	einfo "Pi discovers skills from user/project dirs, so activate it with:"
	einfo "  cp -r ${EPREFIX}/usr/share/pi/skills/migrate-xdg ~/.agents/skills/"
}