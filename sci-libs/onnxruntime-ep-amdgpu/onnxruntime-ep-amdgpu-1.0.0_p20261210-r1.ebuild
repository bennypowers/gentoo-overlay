# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# No upstream tags/releases yet; pin the commit. Bump by moving COMMIT.
COMMIT="2d03869c222d061f18818f0ce6a6ca895d66056e"

PYTHON_COMPAT=( python3_{12..14} )

inherit cmake python-single-r1

DESCRIPTION="ONNX Runtime plugin execution providers for AMD GPUs (AMDGPU EP + MIGraphX/HIP backends)"
HOMEPAGE="https://github.com/onnxruntime/onnxruntime-ep-amdgpu"
# Upstream vendors fmt/GSL/json/zlib/protobuf/onnx/flatbuffers/range-v3 via
# FetchContent; they are pre-fetched here so the build sandbox stays closed
# (see FETCHCONTENT_SOURCE_DIR_* in src_configure).
# The rename uses ${PF}: ${P} omits the revision, so revision bumps with a
# moved COMMIT would otherwise collide with the previous distfile's name.
SRC_URI="
	https://github.com/onnxruntime/onnxruntime-ep-amdgpu/archive/${COMMIT}/${PN}-${COMMIT}.tar.gz -> ${PF}.tar.gz
	https://github.com/fmtlib/fmt/releases/download/12.1.0/fmt-12.1.0.zip
	https://github.com/microsoft/GSL/archive/refs/tags/v4.2.1.zip -> GSL-4.2.1.zip
	https://github.com/nlohmann/json/releases/download/v3.12.0/json.tar.xz
	https://github.com/madler/zlib/releases/download/v1.3.1/zlib-1.3.1.tar.xz
	https://github.com/protocolbuffers/protobuf/archive/refs/tags/v34.1.zip -> protobuf-34.1.zip
	https://github.com/onnx/onnx/archive/refs/tags/v1.21.0.zip -> onnx-1.21.0.zip
	https://github.com/google/flatbuffers/archive/refs/tags/v25.12.19.zip -> flatbuffers-25.12.19.zip
	https://github.com/ericniebler/range-v3/archive/refs/tags/0.12.0.zip -> range-v3-0.12.0.zip
"
S="${WORKDIR}/${PN}-${COMMIT}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

# find_package(onnxruntime), find_package(migraphx), find_package(hip) —
# everything else (fmt/GSL/json/zlib/protobuf/onnx/flatbuffers/range-v3)
# is vendored above.
#
# NOTE: the MIGraphX EP calls migraphx::api::onnx_options::set_external_initializer,
# which exists only on AMDMIGraphX's develop branch (upstream's own build script
# builds MIGraphX from develop; see scripts/build_migraphx_ep_standalone.sh).
# No released MIGraphX (tags up to rocm-10.2) provides it, so the migraphx-ep target
# cannot compile against packaged releases yet.
RDEPEND="
	${PYTHON_DEPS}
	sci-libs/onnxruntime[python]
	dev-libs/migraphx
	dev-util/hip
"
DEPEND="${RDEPEND}"
BDEPEND="
	>=dev-build/cmake-4.2
	sys-devel/patch
"

pkg_setup() {
	python-single-r1_pkg_setup
}

src_configure() {
	local mycmakeargs=(
		-DUSE_AMDGPU=ON
		-DUSE_MIGRAPHX=ON
		-DUSE_HIP=ON
		-DUSE_DML=OFF
		# Upstream installs the plugin modules into BINDIR; they are
		# dlopened libraries, not binaries.
		-DCMAKE_INSTALL_BINDIR="$(get_libdir)"
		-DFETCHCONTENT_SOURCE_DIR_FMT="${WORKDIR}/fmt-12.1.0"
		-DFETCHCONTENT_SOURCE_DIR_GSL="${WORKDIR}/GSL-4.2.1"
		-DFETCHCONTENT_SOURCE_DIR_JSON="${WORKDIR}/json"
		-DFETCHCONTENT_SOURCE_DIR_ZLIB="${WORKDIR}/zlib-1.3.1"
		-DFETCHCONTENT_SOURCE_DIR_PROTOBUF="${WORKDIR}/protobuf-34.1"
		-DFETCHCONTENT_SOURCE_DIR_ONNX="${WORKDIR}/onnx-1.21.0"
		-DFETCHCONTENT_SOURCE_DIR_FLATBUFFERS="${WORKDIR}/flatbuffers-25.12.19"
		-DFETCHCONTENT_SOURCE_DIR_RANGE-V3="${WORKDIR}/range-v3-0.12.0"
	)
	cmake_src_configure
}

src_install() {
	cmake_src_install

	# Import-time registration shim, mirroring what the upstream wheel's
	# generated __init__.py does: `import onnxruntime_ep_amdgpu` makes
	# AMDGPUExecutionProvider available to ort.InferenceSession.
	local shim="${T}/onnxruntime_ep_amdgpu.py"
	cat > "${shim}" <<-EOF || die
		\"\"\"Register the AMDGPU plugin EP with ONNX Runtime.\"\"\"

		import onnxruntime as ort

		ort.register_execution_provider_library(
		    "AMDGPUExecutionProvider",
		    "${EPREFIX}/usr/$(get_libdir)/libamdgpu-ep.so",
		)
	EOF
	insinto "$(python_get_sitedir)"
	doins "${shim}"
	python_optimize "${ED}$(python_get_sitedir)"
}

pkg_postinst() {
	einfo "Plugin modules installed in /usr/$(get_libdir):"
	einfo "  libamdgpu-ep.so      AMDGPUExecutionProvider"
	einfo "  libmigraphx-backend.so / libhip-backend.so (loaded by the EP)"
	einfo ""
	einfo "Usage from python:"
	einfo "  import onnxruntime as ort"
	einfo "  import onnxruntime_ep_amdgpu  # registers the EP"
	einfo "  ort.InferenceSession(model, providers=[\"AMDGPUExecutionProvider\", \"CPUExecutionProvider\"])"
}
