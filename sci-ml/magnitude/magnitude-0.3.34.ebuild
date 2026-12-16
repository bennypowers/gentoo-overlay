# Copyright 2026 Benny Powers
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# Upstream tags releases as a scoped npm package name on the GitHub repo, and
# the auto-generated source archive slug follows that tag.
MY_TAG="@magnitudedev/cli@${PV}"
MY_SRC_SLUG="magnitude--magnitudedev-cli-${PV}"

DESCRIPTION="Open source inference engine that runs open models across GPU, RAM, and SSD"
HOMEPAGE="
	https://magnitude.dev/
	https://github.com/magnitudedev/magnitude
"
SRC_URI="
	https://github.com/magnitudedev/magnitude/archive/refs/tags/${MY_TAG}.tar.gz -> ${P}.tar.gz
	https://github.com/bennypowers/gentoo-overlay/releases/download/magnitude/${PN}-${PV}-npm-deps.tar.xz
	https://github.com/bennypowers/gentoo-overlay/releases/download/magnitude/${PN}-${PV}-cargo-deps.tar.xz
	https://github.com/bennypowers/gentoo-overlay/releases/download/magnitude/${PN}-${PV}-planner-bundle.bundle
"

S="${WORKDIR}/${MY_SRC_SLUG}"

LICENSE="Apache-2.0"
SLOT="0"

# bun --compile only builds the target of the running bun; an arm64 build needs
# a bun-arm64 base and its own verification.
KEYWORDS="~amd64"

# The service and CLI are bun-compiled single-file executables that embed the
# bun runtime; portage must not repack them.
RESTRICT="strip"
QA_PREBUILT="
	usr/lib64/magnitude/cli/${PV}/magnitude
	usr/lib64/magnitude/cli/${PV}/magnitude-service
"

RDEPEND="
	sys-apps/ripgrep
"
DEPEND="${RDEPEND}"
BDEPEND="
	>=dev-lang/bun-bin-1.4.3
	>=dev-lang/rust-1.91
	dev-build/cmake
"

src_prepare() {
	default

	# Vendored dependencies land flat in WORKDIR; move them into place.
	mv "${WORKDIR}/node_modules" "${S}/node_modules" || die
	mv "${WORKDIR}/vendor" "${WORKDIR}/cargo-vendor" || die

	# Use the system ripgrep instead of the embedded prebuilt payload.
	eapply "${FILESDIR}/${P}-system-ripgrep.patch"
}

src_compile() {
	# Keep every scratch write inside the sandbox-allowed directories.
	export TMPDIR="${T}/tmp"
	mkdir -p "${TMPDIR}" || die

	# Vendored crates: offline directory source replacing crates-io.
	export CARGO_HOME="${WORKDIR}/cargo-home"
	mkdir -p "${CARGO_HOME}" || die
	cat > "${CARGO_HOME}/config.toml" <<-EOF || die
		[source.crates-io]
		replace-with = "vendored-sources"

		[source.vendored-sources]
		directory = "${WORKDIR}/cargo-vendor"

		[net]
		offline = true
	EOF
	export CARGO_TARGET_DIR="${WORKDIR}/cargo-target"

	cd "${S}" || die

	# Writes the generated version module from packages/launcher/package.json.
	bun run packages/version/scripts/generate-version.ts || die

	# Native helpers: the desktop-host addon and the protected command helper,
	# both plain C compiled by the system compiler.
	MAGNITUDE_NATIVE_ARCH=x64 bun run packages/daemon-management/scripts/build-native.ts || die

	# The CLI: bun-compiled single-file executable.
	bun build cli/src/index.ts \
		--compile \
		--target=bun-linux-x64 \
		--outfile=bin/magnitude-cli \
		--external electron \
		--external chromium-bidi \
		--define process.platform='"linux"' \
		--define process.arch='"x64"' || die

	# The service (ACN): builds the web app with vite and compiles it in.
	bun -e '
		const m = await import("./packages/release/scripts/build/acn.ts")
		await m.buildAcnBinary("bun-linux-x64")
	' || die

	# The Rust inference engine. Upstream drops DWARF from the release ELF
	# while keeping .symtab and .eh_frame.
	export RUSTFLAGS="-C strip=debuginfo"
	cargo build --release --locked \
		--manifest-path inference/Cargo.toml \
		-p magnitude-service-server \
		--bin magnitude-inference || die
	# The planner bundle resolves catalog entries against huggingface.co, which
	# the network sandbox forbids; ship the bundle built at prepare time and let
	# the tool verify it and skip ("already current").
	mkdir -p inference/target/catalog-inputs || die
	cp "${DISTDIR}/${PN}-${PV}-planner-bundle.bundle" \
		inference/target/catalog-inputs/model-planner-inputs.bundle || die
	cargo run --release --locked \
		--manifest-path inference/Cargo.toml \
		-p magnitude-service-catalog-tool -- \
		build-bundle \
		--output inference/target/catalog-inputs/model-planner-inputs.bundle \
		--model-store "${T}/no-models" || die
}

src_install() {
	# The CLI-only layout the application bootstrap resolves: <root>/cli/<version>/
	# holds the CLI, the service, and their native helpers side by side.
	local cli_dir="/usr/$(get_libdir)/magnitude/cli/${PV}"
	exeinto "${cli_dir}"
	newexe bin/magnitude-cli magnitude
	newexe bin/magnitude-service magnitude-service
	doexe "${S}/packages/daemon-management/dist/native/linux-x64/desktop-host.node"
	doexe "${S}/packages/daemon-management/dist/native/linux-x64/magnitude-command"
	insinto "${cli_dir}"
	doins LICENSE

	# The inference installation the engine resolver expects:
	# <root>/inference/{installation.json,bin,runtime,catalog} per upstream's
	# INFERENCE_INSTALLATION_DIRECTORIES contract.
	local icn_dir="/usr/$(get_libdir)/magnitude/inference"
	exeinto "${icn_dir}/bin"
	newexe "${CARGO_TARGET_DIR}/release/magnitude-inference" magnitude-inference
	insinto "${icn_dir}/catalog"
	doins inference/target/catalog-inputs/model-planner-inputs.bundle
	# The resolver requires the runtime/ directory to exist even when the
	# engine bundles no libraries there (GPU backends load from the drivers).
	keepdir "${icn_dir}/runtime"

	local native_build
	native_build=$("${WORKDIR}/cargo-target/release/magnitude-inference" version --json |
		sed -n 's/.*"native_build":"\([^"]*\)".*/\1/p')
	[[ -n ${native_build} ]] || die "could not read the engine native_build identity"
	insinto "${icn_dir}"
	printf '{"nativeBuild":"%s","schemaVersion":1}\n' "${native_build}" > "${T}/installation.json" || die
	doins "${T}/installation.json"

	# The CLI resolves its installation from its own executable path, so the
	# entry point is a wrapper that points the service at the installed engine
	# instead of letting it download a native runtime.
	exeinto /usr/bin
	cat > "${T}/magnitude" <<-EOF || die
		#!/bin/sh
		: "\${MAGNITUDE_ICN_PATH:=${EPREFIX}${icn_dir}/installation.json}"
		export MAGNITUDE_ICN_PATH
		exec "${EPREFIX}${cli_dir}/magnitude" "\$@"
	EOF
	newexe "${T}/magnitude" magnitude
}

pkg_postinst() {
	elog "Magnitude runs open-weight models locally. Start with:"
	elog
	elog "  magnitude serve     run the inference server in the foreground"
	elog "  magnitude models    find, download, and run local models"
	elog "  magnitude docs      bundled documentation for agents"
	elog
	elog "Models and state live under ~/.magnitude."
	elog
	elog "The engine selects GPU backends (Vulkan, CUDA) from your drivers at"
	elog "runtime; nothing GPU-related is required at build time."
	elog
	elog "'magnitude update' replaces a user-level install; with this portage"
	elog "package, upgrade via portage instead."
}
