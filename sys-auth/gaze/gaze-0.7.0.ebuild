# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	adler2@2.0.1
	aead@0.6.1
	aes-gcm@0.11.1
	aes@0.9.4
	aho-corasick@1.1.5
	allocator-api2@0.2.22
	anstream@1.0.1
	anstyle-parse@1.0.1
	anstyle-query@1.1.6
	anstyle-wincon@3.0.12
	anstyle@1.0.15
	anyhow@1.0.105
	approx@0.5.1
	ar_archive_writer@0.5.5
	async-trait@0.1.92
	atomic_refcell@0.1.14
	autocfg@1.5.2
	aws-lc-rs@1.20.0
	aws-lc-sys@0.48.0
	base64@0.22.1
	base64@0.23.1
	bit-set@0.5.3
	bit-vec@0.6.3
	bitfield-macros@0.19.5
	bitfield@0.19.5
	bitflags@1.3.2
	bitflags@2.13.2
	block-buffer@0.10.4
	block-buffer@0.12.3
	bumpalo@3.20.4
	by_address@1.2.1
	bytemuck@1.25.2
	byteorder-lite@0.1.0
	bytes@1.12.2
	bzip2@0.6.1
	cairo-rs@0.22.11
	cairo-sys-rs@0.22.9
	castaway@0.2.4
	cc@1.15.0
	cfg-expr@0.20.11
	cfg-if@1.0.5
	cfg_aliases@0.2.2
	cipher@0.5.3
	clang-sys@1.9.1
	clang@2.1.0
	clap@4.6.10
	clap_builder@4.6.10
	clap_complete@4.6.12
	clap_derive@4.6.9
	clap_lex@1.1.2
	cmake@0.1.58
	cmov@0.5.4
	colorchoice@1.0.6
	compact_str@0.9.1
	concat-string@1.0.1
	console@0.16.8
	const-oid@0.10.3
	constant_time_eq@0.6.2
	convert_case@0.10.0
	cpubits@0.1.1
	cpufeatures@0.2.17
	cpufeatures@0.3.2
	crc32fast@1.5.6
	critical-section@1.2.0
	crossterm@0.29.0
	crossterm_winapi@0.9.1
	crypto-common@0.1.7
	crypto-common@0.2.2
	csscolorparser@0.6.2
	ctr@0.10.1
	ctutils@0.4.9
	darling@0.24.1
	darling_core@0.24.1
	darling_macro@0.24.1
	deflate64@0.1.12
	deltae@0.3.2
	deranged@0.5.9
	derive_more-impl@2.1.1
	derive_more@2.1.1
	dialoguer@0.12.1
	digest@0.10.7
	digest@0.11.3
	document-features@0.2.12
	dunce@1.0.5
	either@1.19.0
	encode_unicode@1.0.0
	endi@1.1.1
	enumflags2@0.7.12
	enumflags2_derive@0.7.12
	equivalent@1.0.3
	errno@0.3.15
	euclid@0.22.14
	fancy-regex@0.11.0
	fastrand@2.5.0
	field-offset@0.3.7
	filedescriptor@0.8.3
	find-msvc-tools@0.1.18
	finl_unicode@1.5.1
	fixedbitset@0.4.2
	flate2@1.1.11
	fnv@1.0.7
	foldhash@0.2.0
	futures-channel@0.3.34
	futures-core@0.3.34
	futures-executor@0.3.34
	futures-io@0.3.34
	futures-macro@0.3.34
	futures-sink@0.3.34
	futures-task@0.3.34
	futures-util@0.3.34
	futures@0.3.34
	gdk-pixbuf-sys@0.22.9
	gdk-pixbuf@0.22.11
	gdk4-sys@0.11.5
	gdk4@0.11.5
	generic-array@0.14.7
	getrandom@0.2.17
	getrandom@0.3.4
	getrandom@0.4.4
	ghash@0.6.0
	gio-sys@0.22.11
	gio@0.22.11
	glam@0.30.10
	glam@0.31.1
	glam@0.32.1
	glam@0.33.12
	glib-macros@0.22.11
	glib-sys@0.22.11
	glib@0.22.11
	glob@0.3.4
	gobject-sys@0.22.9
	graphene-rs@0.22.8
	graphene-sys@0.22.9
	gsk4-sys@0.11.5
	gsk4@0.11.5
	gstreamer-app-sys@0.25.4
	gstreamer-app@0.25.2
	gstreamer-base-sys@0.25.4
	gstreamer-base@0.25.4
	gstreamer-sys@0.25.4
	gstreamer-video-sys@0.25.4
	gstreamer-video@0.25.4
	gstreamer@0.25.4
	gtk4-macros@0.11.5
	gtk4-sys@0.11.5
	gtk4@0.11.5
	hashbrown@0.17.2
	heck@0.5.0
	hex@0.4.3
	hmac@0.13.0
	hostname-validator@1.1.1
	http@1.6.0
	httparse@1.10.1
	hybrid-array@0.4.16
	ident_case@1.0.1
	image@0.25.10
	indexmap@2.15.0
	indoc@2.0.9
	inout@0.2.6
	instability@0.3.14
	is_executable@1.0.6
	is_terminal_polyfill@1.70.2
	itertools@0.14.0
	itertools@0.15.0
	itoa@1.0.19
	jobserver@0.1.36
	js-sys@0.3.107
	kasuari@0.4.13
	kstring@2.0.5
	lab@0.11.0
	lazy_static@1.5.1
	libadwaita-sys@0.9.2
	libadwaita@0.9.2
	libbz2-rs-sys@0.2.8
	libc@0.2.192
	libloading@0.9.1
	libm@0.2.16
	line-clipping@0.3.8
	linereader@0.4.0
	linux-raw-sys@0.12.1
	litrs@1.1.0
	lock_api@0.4.14
	lock_api@0.5.0
	log@0.4.35
	lru@0.18.5
	lzma-rust2@0.26.1
	mac_address@1.2.2
	matchers@0.2.0
	matrixmultiply@0.3.11
	mbox@0.7.1
	memchr@2.8.4
	memmem@0.1.1
	memoffset@0.9.1
	minimal-lexical@0.2.1
	miniz_oxide@0.9.1
	mio@1.2.6
	moxcms@0.8.2
	muldiv@1.0.1
	nalgebra-macros@0.3.0
	nalgebra@0.35.0
	ndarray@0.17.2
	nix@0.29.0
	nix@0.32.0
	nom@7.1.3
	nu-ansi-term@0.50.3
	num-bigint@0.4.8
	num-complex@0.4.6
	num-conv@0.2.2
	num-derive@0.4.2
	num-integer@0.1.47
	num-rational@0.4.2
	num-traits@0.2.19
	num_threads@0.1.8
	object@0.39.1
	oid@0.2.1
	once_cell@1.21.4
	once_cell_polyfill@1.70.2
	opencv-binding-generator@0.108.0
	opencv@0.102.0
	option-operations@0.6.1
	ordered-float@4.6.0
	ordered-stream@0.2.1
	ort-sys@2.0.0-rc.15
	ort@2.0.0-rc.15
	palette@0.7.7
	palette_derive@0.7.7
	palette_math@0.7.7
	pango-sys@0.22.11
	pango@0.22.9
	pangocairo-sys@0.22.9
	pangocairo@0.22.9
	parking_lot@0.12.5
	parking_lot@0.13.0
	parking_lot_core@0.10.0
	parking_lot_core@0.9.12
	pastey@0.2.3
	pbkdf2@0.13.0
	percent-encoding@2.3.2
	pest@2.9.7
	pest_derive@2.9.7
	pest_generator@2.9.7
	pest_meta@2.9.7
	pest_stack_guard@1.0.1
	phf@0.11.3
	phf_codegen@0.11.3
	phf_generator@0.11.3
	phf_macros@0.11.3
	phf_shared@0.11.3
	picky-asn1-der@0.5.9
	picky-asn1-x509@0.15.6
	picky-asn1@0.10.3
	pin-project-lite@0.2.19
	pkg-config@0.3.34
	polib@0.3.0
	polyval@0.7.3
	portable-atomic-util@0.2.8
	portable-atomic@1.15.0
	powerfmt@0.2.1
	ppmd-rust@1.6.0
	proc-macro-crate@3.5.0
	proc-macro2@1.0.107
	psm@0.1.32
	pxfm@0.2.2
	quote@1.0.47
	r-efi@5.3.0
	r-efi@7.2.0
	rand@0.8.8
	rand_core@0.10.1
	rand_core@0.6.4
	ratatui-core@0.1.2
	ratatui-crossterm@0.1.2
	ratatui-macros@0.7.2
	ratatui-termina@0.1.0
	ratatui-termwiz@0.1.2
	ratatui-widgets@0.3.2
	ratatui@0.30.2
	rawpointer@0.2.1
	redox_syscall@0.5.18
	redox_syscall@0.9.5
	regex-automata@0.4.19
	regex-syntax@0.8.12
	regex@1.13.2
	ring@0.17.14
	rustc_version@0.4.1
	rustix@1.1.7
	rustls-pki-types@1.16.0
	rustls-webpki@0.103.17
	rustls@0.23.49
	rustversion@1.0.23
	ryu@1.0.23
	scopeguard@1.2.0
	semver@1.0.28
	serde@1.0.230
	serde_bytes@0.11.19
	serde_core@1.0.230
	serde_derive@1.0.230
	serde_json@1.0.157
	serde_plain@1.0.2
	serde_repr@0.1.21
	serde_spanned@1.1.3
	sha1@0.11.0
	sha2@0.10.9
	sha2@0.11.3
	sharded-slab@0.1.7
	shell-words@1.1.1
	shlex@2.0.1
	signal-hook-mio@0.2.5
	signal-hook-registry@1.4.9
	signal-hook@0.3.18
	simba@0.10.2
	simd-adler32@0.3.10
	siphasher@1.0.5
	slab@0.4.12
	smallvec@1.16.7
	socket2@0.6.7
	stable_deref_trait@1.2.1
	stacker@0.1.25
	static_assertions@1.1.0
	strsim@0.11.1
	strum@0.28.0
	strum_macros@0.28.0
	subtle@2.6.1
	syn@1.0.109
	syn@2.0.119
	syn@3.0.10
	system-deps@7.0.8
	system-deps@9.0.1
	target-lexicon@0.12.16
	target-lexicon@0.13.5
	tempfile@3.27.0
	termina@0.3.3
	terminfo@0.9.0
	termios@0.3.3
	termwiz@0.23.3
	thiserror-impl@1.0.69
	thiserror-impl@2.0.21
	thiserror@1.0.69
	thiserror@2.0.21
	thread_local@1.1.10
	time-core@0.1.9
	time@0.3.55
	tokio-macros@2.7.2
	tokio@1.55.0
	toml@1.2.3+spec-1.1.0
	toml_datetime@1.1.3+spec-1.1.0
	toml_edit@0.25.22+spec-1.1.0
	toml_parser@1.1.7+spec-1.1.0
	toml_writer@1.2.0+spec-1.1.0
	tracing-attributes@0.1.32
	tracing-core@0.1.37
	tracing-log@0.2.0
	tracing-subscriber@0.3.24
	tracing@0.1.45
	tss-esapi-sys@0.6.0
	tss-esapi@7.7.0
	typed-path@0.13.0
	typenum@1.20.1
	ucd-trie@0.1.8
	uds_windows@1.2.1
	unicode-ident@1.0.27
	unicode-segmentation@1.14.0
	unicode-truncate@2.0.1
	unicode-width@0.2.3
	universal-hash@0.6.1
	untrusted@0.9.0
	ureq-proto@0.7.2
	ureq@3.6.0
	utf8-zero@0.8.1
	utf8parse@0.2.2
	uuid@1.29.3
	valuable@0.1.1
	vcpkg@0.2.15
	version-compare@0.2.2
	version_check@0.9.5
	vtparse@0.6.2
	wasi@0.11.1+wasi-snapshot-preview1
	wasip2@1.0.4+wasi-0.2.12
	wasm-bindgen-macro-support@0.2.130
	wasm-bindgen-macro@0.2.130
	wasm-bindgen-shared@0.2.130
	wasm-bindgen@0.2.130
	webpki-roots@1.0.12
	wezterm-bidi@0.2.3
	wezterm-blob-leases@0.1.1
	wezterm-color-types@0.3.0
	wezterm-dynamic-derive@0.1.1
	wezterm-dynamic@0.2.1
	wezterm-input-types@0.1.0
	which@8.0.7
	wide@1.8.0
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	winapi@0.3.9
	windows-collections@0.3.2
	windows-core@0.62.2
	windows-future@0.3.2
	windows-implement@0.60.2
	windows-interface@0.59.3
	windows-link@0.101.0
	windows-link@0.2.1
	windows-numerics@0.3.1
	windows-result@0.4.1
	windows-strings@0.5.1
	windows-sys@0.101.0
	windows-sys@0.52.0
	windows-sys@0.61.2
	windows-targets@0.52.6
	windows-threading@0.2.1
	windows@0.62.2
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_msvc@0.52.6
	windows_i686_gnu@0.52.6
	windows_i686_gnullvm@0.52.6
	windows_i686_msvc@0.52.6
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_msvc@0.52.6
	winnow@1.0.5
	winsplit@0.1.0
	wit-bindgen@0.57.1
	zbus@6.8.0
	zbus_macros@6.8.0
	zbus_utils@6.2.0
	zcheapstr@1.4.0
	zeroize@1.9.2
	zeroize_derive@1.5.0
	zip@9.10.0
	zlib-rs@0.6.10
	zmij@1.0.23
	zocket@0.2.1
	zopfli@0.8.4
	zoter@0.3.0
	zruntime@0.2.5
	zstd-safe@8.4.0
	zstd-sys@2.2.0+zstd.1.6.0
	zstd@0.14.5
	zune-core@0.5.5
	zune-jpeg@0.5.17
"
RUST_MIN_VER="1.96.0"

inherit cargo desktop gnome2-utils systemd xdg-utils

DESCRIPTION="Facial authentication for Linux"
HOMEPAGE="
	https://gaze.gundulabs.com
	https://github.com/GunduLabs/Gaze
"
SRC_URI="
	https://github.com/GunduLabs/Gaze/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	${CARGO_CRATE_URIS}
"

S="${WORKDIR}/${P}"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+="
	Apache-2.0 Apache-2.0-with-LLVM-exceptions BSD CDLA-Permissive-2.0
	ISC MIT Unicode-3.0 Unicode-DFS-2016 WTFPL-2 ZLIB BZIP2
	|| ( CC0-1.0 MIT-0 )
"
LICENSE+=" || ( Apache-2.0 MIT )"
SLOT="0"
KEYWORDS="~amd64"
IUSE="gnome gui openvino"

RDEPEND="
	app-crypt/tpm2-tss:=
	dev-libs/openssl:=
	media-libs/gst-plugins-base:1.0
	media-libs/gst-plugins-good:1.0
	media-plugins/gst-plugins-jpeg
	media-plugins/gst-plugins-v4l2
	media-libs/gstreamer:1.0
	media-libs/libv4l
	media-video/pipewire[gstreamer]
	media-libs/opencv:=
	sci-libs/onnxruntime:=
	sys-libs/pam
	openvino? ( sci-libs/openvino )
	gui? (
		gui-libs/gtk:4
		gui-libs/libadwaita:1
	)
	gnome? ( gnome-base/gnome-shell )
"
DEPEND="${RDEPEND}"
BDEPEND="
	llvm-core/clang
	virtual/pkgconfig
"

RESTRICT="test"

QA_FLAGS_IGNORED="
	usr/bin/gazed
	usr/bin/gaze
	usr/bin/gaze-gui
	usr/lib*/security/pam_gaze.so
"

src_prepare() {
	default
	if ! use gnome; then
		sed -i 's| -/etc/dconf/db$||' packaging/systemd/gazed.service || die
	fi

	# ort's workspace-level features include openvino/vitis which require
	# optional system libs. Gate them behind the openvino USE flag.
	if use openvino; then
		sed -i 's|ort = {.*}|ort = { workspace = true, features = ["openvino", "vitis"] }|' \
			crates/gazed/Cargo.toml || die
	else
		sed -i 's|ort = { workspace = true }|ort = { workspace = true }|' \
			crates/gazed/Cargo.toml
		# Remove openvino and vitis from workspace ort deps
		sed -i 's|default-features = false, features = \[.*\]|default-features = false, features = ["std", "ndarray", "tracing", "load-dynamic", "api-21"]|' \
			Cargo.toml || die
	fi
}

src_configure() {
	cargo_src_configure
}

src_compile() {
	export ORT_LIB_LOCATION="${ESYSROOT}/usr/$(get_libdir)"
	export ORT_PREFER_DYNAMIC_LINK=1

	# Build gazed daemon (gaze-vision with detection feature pulls in ort/ONNX Runtime)
	# and client binaries. The `gazed` crate unconditionally uses gaze-vision/detection
	# and ort; client binaries use gaze-core without ort to avoid AVX2 requirements.
	local target_args=( -p gazed )
	set -- "${CARGO}" build $(usex debug "" --release) ${ECARGO_ARGS[@]} "${target_args[@]}"
	einfo "${@}"
	cargo_env "${@}" || die "daemon build failed"

	target_args=( -p gaze-cli -p pam-gaze )
	if use gui; then
		target_args+=( -p gaze-gui )
	fi
	set -- "${CARGO}" build $(usex debug "" --release) ${ECARGO_ARGS[@]} "${target_args[@]}"
	einfo "${@}"
	cargo_env "${@}" || die "client build failed"
}

src_install() {
	local target_dir
	target_dir=$(cargo_target_dir)

	dobin "${target_dir}/gazed"
	dobin "${target_dir}/gaze"
	use gui && dobin "${target_dir}/gaze-gui"

	exeinto "/usr/$(get_libdir)/security"
	newexe "${target_dir}/libpam_gaze.so" pam_gaze.so
	# Backwards-compat symlink (pam-gaze-grosshack was merged into pam-gaze in 0.6.0)
	dosym pam_gaze.so pam_gaze_grosshack.so

	insinto /etc/gaze
	doins packaging/config/config.toml

	insinto /etc/dbus-1/system.d
	doins packaging/config/com.gundulabs.Gaze.conf

	insinto /usr/share/polkit-1/actions
	doins packaging/config/com.gundulabs.gaze.policy

	systemd_dounit packaging/systemd/gazed.service

	if use gui; then
		domenu packaging/gui/com.gundulabs.Gaze.desktop
		doicon -s scalable packaging/gui/com.gundulabs.Gaze.svg
		insinto /usr/share/metainfo
		doins packaging/gui/com.gundulabs.Gaze.metainfo.xml
	fi

	if use gnome; then
		local extdir="/usr/share/gnome-shell/extensions/gaze@gundulabs.com"
		insinto "${extdir}"
		doins integrations/gnome-shell/{metadata.json,extension.js,prefs.js}

		insinto /usr/share/glib-2.0/schemas
		doins packaging/config/org.gnome.shell.extensions.gaze.gschema.xml
	fi
}

pkg_postinst() {
	use gui && xdg_desktop_database_update && xdg_icon_cache_update
	use gnome && gnome2_schemas_update

	elog "The gazed daemon downloads ML models on first use."
	elog "To start: systemctl enable --now gazed"
	elog "To enroll: gaze enroll"
	elog ""
	elog "For TPM-sealed template encryption, set encrypt_templates = true"
	elog "in /etc/gaze/config.toml (requires a TPM 2.0)."
	elog ""
	elog "To enable face auth, add pam_gaze.so to your PAM stack."
	elog "Example /etc/pam.d entry for a lock screen:"
	elog "  auth [success=done default=ignore] pam_gaze.so"
	elog "See https://gaze.gundulabs.com for PAM integration guides."
}

pkg_postrm() {
	use gui && xdg_desktop_database_update && xdg_icon_cache_update
	use gnome && gnome2_schemas_update
}
