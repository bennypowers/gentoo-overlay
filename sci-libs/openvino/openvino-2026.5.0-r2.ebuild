# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{11,12,13} )

inherit cmake flag-o-matic python-single-r1

DESCRIPTION="Deep learning model optimization and deployment toolkit"
HOMEPAGE="https://docs.openvino.ai/"

# GCC 16 -Wfree-nonheap-object false positive in std::vector move assignment
# upstream bug: https://github.com/openvinotoolkit/openvino/issues/XXXXX
_COMMIT="f36b4c17f38cabca6d928606a1a0c996698fa5eb"
_ONEDNN_CPU="12bc410b707814ea1e9082094cb2e930c9e6c319"
_ONEDNN_GPU="6038ce6eadf35b5ffe268bd7017de4b149625147"
_XBYAK="431abd865e70a46d56f5aa0e1f87572decb60169"
_MLAS="d1bc25ec4660cddd87804fcf03b2411b5dfb2e94"
_ITTAPI="ca45fef1a12cef3316e6ff362a4d36571270e392"
_JSON="9cca280a4d0ccf0c08f47a99aa71d1b0e52f8d03"
_ONNX="2bb50465112feca9003e1ed654d77f01ff1415ca"
_PROTOBUF="d6511091a0cab1ad13f676a02676ad2a0e5eb9ae"
_PYBIND11="45fab4087eaaff234227a10cf7845e8b07f28a98"
_GFLAGS="8f30ebfb2b206a8bd3a97ffe3b59009a952343e6"
_TELEMETRY="8abddc3dbc8beb04a39b5ea40cbba5020317102f"
_CL_HEADERS="6fe718c31a45fe25151362a72ef041c3a1047cbd"
_CLHPP="5661a0efc215b1e05d3b90315c64f670101fdbde"
_TERNOCL="43ce83e1cdec77ecf83bf5680b1d4393d1b1e7e6"
_ZLIB="51b7f2abdade71cd9bb0e7a373ef2610ec6f9daf"
# Abseil pinned by the protobuf submodule's own tree (newer system Abseil
# dropped absl::if_constexpr, which protobuf's target list still references)
_ABSEIL="4a2c63365eff8823a5221db86ef490e828306f9d"

# Distfiles and patches are named after the base version (no -rN revision),
# shared across revisions. Note: standalone `ebuild <file>` runs on this
# system parse PV without the revision, so ${P} naming would break local
# fetch/test; the base name works for both emerge and local ebuild runs.
_OV_DIST="openvino-${PV%-r[0-9]*}"

SRC_URI="
	https://github.com/openvinotoolkit/openvino/archive/${_COMMIT}.tar.gz
		-> ${_OV_DIST}.tar.gz
	https://github.com/openvinotoolkit/oneDNN/archive/${_ONEDNN_CPU}.tar.gz
		-> ${_OV_DIST}-onednn-cpu.tar.gz
	https://github.com/herumi/xbyak/archive/${_XBYAK}.tar.gz
		-> ${_OV_DIST}-xbyak.tar.gz
	https://github.com/openvinotoolkit/mlas/archive/${_MLAS}.tar.gz
		-> ${_OV_DIST}-mlas.tar.gz
	https://github.com/intel/ittapi/archive/${_ITTAPI}.tar.gz
		-> ${_OV_DIST}-ittapi.tar.gz
	https://github.com/nlohmann/json/archive/${_JSON}.tar.gz
		-> ${_OV_DIST}-nlohmann-json.tar.gz
	https://github.com/onnx/onnx/archive/${_ONNX}.tar.gz
		-> ${_OV_DIST}-onnx.tar.gz
	https://github.com/protocolbuffers/protobuf/archive/${_PROTOBUF}.tar.gz
		-> ${_OV_DIST}-protobuf.tar.gz
	https://github.com/gflags/gflags/archive/${_GFLAGS}.tar.gz
		-> ${_OV_DIST}-gflags.tar.gz
	https://github.com/openvinotoolkit/telemetry/archive/${_TELEMETRY}.tar.gz
		-> ${_OV_DIST}-telemetry.tar.gz
	https://github.com/madler/zlib/archive/${_ZLIB}.tar.gz
		-> ${_OV_DIST}-zlib.tar.gz
	https://github.com/abseil/abseil-cpp/archive/${_ABSEIL}.tar.gz
		-> ${_OV_DIST}-abseil-cpp.tar.gz
	gpu? (
		https://github.com/oneapi-src/oneDNN/archive/${_ONEDNN_GPU}.tar.gz
			-> ${_OV_DIST}-onednn-gpu.tar.gz
		https://github.com/KhronosGroup/OpenCL-Headers/archive/${_CL_HEADERS}.tar.gz
			-> ${_OV_DIST}-opencl-headers.tar.gz
		https://github.com/KhronosGroup/OpenCL-CLHPP/archive/${_CLHPP}.tar.gz
			-> ${_OV_DIST}-opencl-clhpp.tar.gz
		https://github.com/libxsmm/TernOCL/archive/${_TERNOCL}.tar.gz
			-> ${_OV_DIST}-ternocl.tar.gz
	)
	python? (
		https://github.com/pybind/pybind11/archive/${_PYBIND11}.tar.gz
			-> ${_OV_DIST}-pybind11.tar.gz
	)
	js? (
		https://github.com/bennypowers/gentoo-overlay/releases/download/openvino-node-api-headers-v1.9.0/node-api-headers-v1.9.0.tar.gz
			-> ${_OV_DIST}-node-api-headers.tar.gz
		https://github.com/bennypowers/gentoo-overlay/releases/download/openvino-node-addon-api-v8.9.0/node-addon-api-v8.9.0.tar.gz
			-> ${_OV_DIST}-node-addon-api.tar.gz
	)
"

S="${WORKDIR}/openvino-${_COMMIT}"

PATCHES=(
	"${FILESDIR}/${_OV_DIST}-install-paths.patch"
	"${FILESDIR}/${_OV_DIST}-node-deps.patch"
	"${FILESDIR}/${_OV_DIST}-gpu-lib64.patch"
)
# ${_OV_DIST}-onnx-protobuf-export.patch is applied in src_prepare:
# it targets the bundled ONNX (a vendored submodule), not the primary tree.

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="~amd64"

IUSE="gpu js python test"
RESTRICT="!test? ( test )"

REQUIRED_USE="python? ( ${PYTHON_REQUIRED_USE} )"

RDEPEND="
	app-arch/snappy
	dev-cpp/tbb:=
	dev-libs/pugixml
	gpu? (
		virtual/opencl
	)
	python? (
		${PYTHON_DEPS}
	)
"

DEPEND="
	${RDEPEND}
	dev-libs/flatbuffers
	gpu? (
		dev-util/opencl-headers
	)
"

BDEPEND="
	>=dev-build/cmake-3.26
	python? (
		$(python_gen_cond_dep '
			dev-python/setuptools[${PYTHON_USEDEP}]
			dev-python/wheel[${PYTHON_USEDEP}]
		')
	)
"

pkg_setup() {
	use python && python-single-r1_pkg_setup
}

src_prepare() {
	# System ONNX's cmake config has transitive absl deps that require
	# find_package(absl) — which OpenVINO's cmake never calls. Force bundled.
	sed -i \
		's/find_package(ONNX 1.16.2 QUIET COMPONENTS onnx onnx_proto NO_MODULE)/set(ONNX_FOUND FALSE)/' \
		thirdparty/dependencies.cmake || die

	# onnx_proto links libprotobuf-lite, which OpenVINO's protobuf build
	# (protobuf_INSTALL=OFF) keeps out of every export set, breaking
	# install(EXPORT ONNXTargets). Add it to the export set.
	patch -p1 < "${FILESDIR}/${_OV_DIST}-onnx-protobuf-export.patch" || die

	# The Abseil pin predates <cstdint> hygiene: several headers use
	# uintptr_t/intptr_t without including it, which GCC 16 no longer
	# provides transitively.
	local f
	for f in $(grep -rlE 'u?intptr_t' thirdparty/protobuf/protobuf/third_party/abseil-cpp/absl \
			--include='*.h' --include='*.cc' --include='*.ipp'); do
		if ! grep -qE '#include <cstdint>|#include <stdint\.h>' "${f}"; then
			sed -i '0,/#include/ s//#include <cstdint>\n&/' "${f}" || die
		fi
	done

	cmake_src_prepare
}

_unpack_submodule() {
	local tarball="${1}" dest="${S}/${2}"
	mkdir -p "${dest}" || die
	tar -xf "${DISTDIR}/${tarball}" --strip-components=1 -C "${dest}" || die
}

src_unpack() {
	unpack "${_OV_DIST}.tar.gz"

	_unpack_submodule "${_OV_DIST}-onednn-cpu.tar.gz" "src/plugins/intel_cpu/thirdparty/onednn"
	_unpack_submodule "${_OV_DIST}-xbyak.tar.gz" "thirdparty/xbyak"
	_unpack_submodule "${_OV_DIST}-mlas.tar.gz" "src/plugins/intel_cpu/thirdparty/mlas"
	_unpack_submodule "${_OV_DIST}-ittapi.tar.gz" "thirdparty/ittapi/ittapi"
	_unpack_submodule "${_OV_DIST}-nlohmann-json.tar.gz" "thirdparty/json/nlohmann_json"
	_unpack_submodule "${_OV_DIST}-onnx.tar.gz" "thirdparty/onnx/onnx"
	_unpack_submodule "${_OV_DIST}-protobuf.tar.gz" "thirdparty/protobuf/protobuf"
	_unpack_submodule "${_OV_DIST}-abseil-cpp.tar.gz" "thirdparty/protobuf/protobuf/third_party/abseil-cpp"
	_unpack_submodule "${_OV_DIST}-gflags.tar.gz" "thirdparty/gflags/gflags"
	_unpack_submodule "${_OV_DIST}-telemetry.tar.gz" "thirdparty/telemetry"
	_unpack_submodule "${_OV_DIST}-zlib.tar.gz" "thirdparty/zlib/zlib"

	if use gpu; then
		_unpack_submodule "${_OV_DIST}-onednn-gpu.tar.gz" "src/plugins/intel_gpu/thirdparty/onednn_gpu"
		_unpack_submodule "${_OV_DIST}-opencl-headers.tar.gz" "thirdparty/ocl/cl_headers"
		_unpack_submodule "${_OV_DIST}-opencl-clhpp.tar.gz" "thirdparty/ocl/clhpp_headers"
		_unpack_submodule "${_OV_DIST}-ternocl.tar.gz" "src/plugins/intel_gpu/thirdparty/TernOCL"
	fi

	if use python; then
		_unpack_submodule "${_OV_DIST}-pybind11.tar.gz" "src/bindings/python/thirdparty/pybind11"
	fi

	if use js; then
		_unpack_submodule "${_OV_DIST}-node-api-headers.tar.gz" "src/bindings/js/node/thirdparty/node-api-headers"
		_unpack_submodule "${_OV_DIST}-node-addon-api.tar.gz" "src/bindings/js/node/thirdparty/node-addon-api"
	fi
}

src_configure() {
	# Upstream cmake forces _FORTIFY_SOURCE=2; strip portage's copy to avoid redefinition
	filter-flags '-Wp,-D_FORTIFY_SOURCE=*' '-D_FORTIFY_SOURCE=*'

	# GCC 16: false positive in std::vector move assign (broadcast.cpp etc)
	append-cxxflags -Wno-free-nonheap-object

	local mycmakeargs=(
		-DBUILD_TESTING=$(usex test ON OFF)
		-DCMAKE_CXX_STANDARD=17
		-DCMAKE_SKIP_RPATH=YES
		-DENABLE_CLANG_FORMAT=OFF
		-DENABLE_CM_FOR_GPU=OFF
		-DENABLE_INTEL_GPU=$(usex gpu ON OFF)
		-DENABLE_INTEL_NPU=OFF
		-DENABLE_NCC_STYLE=OFF
		-DENABLE_ONEDNN_FOR_GPU=$(usex gpu ON OFF)
		-DENABLE_PLUGINS_XML=ON
		-DENABLE_JS=$(usex js ON OFF)
		-DENABLE_PYTHON=$(usex python ON OFF)
		-DENABLE_SAMPLES=OFF
		-DENABLE_SNIPPETS_LIBXSMM_TPP=OFF
		-DENABLE_SYSTEM_FLATBUFFERS=ON
		-DENABLE_SYSTEM_OPENCL=$(usex gpu ON OFF)
		-DENABLE_SYSTEM_PROTOBUF=OFF
		-DENABLE_SYSTEM_PUGIXML=ON
		-DENABLE_SYSTEM_SNAPPY=ON
		-DENABLE_SYSTEM_TBB=ON
		-DENABLE_TBBBIND_2_5=OFF
		-DENABLE_TESTS=$(usex test ON OFF)
		# Bundled protobuf: its third_party/abseil-cpp submodule is empty in
		# the tarball, so the ebuild vendors the pinned Abseil there. Skip
		# protobuf's tests (they need the equally empty utf8_range/googletest
		# submodules).
		-Dprotobuf_BUILD_TESTS=OFF
	)

	if use gpu; then
		mycmakeargs+=(
			-DOpenCL_HPP="${S}/thirdparty/ocl/clhpp_headers/include/CL/opencl.hpp"
			-DOpenCL_INCLUDE_DIR="${S}/thirdparty/ocl/cl_headers"
		)
		append-cxxflags "-isystem${S}/thirdparty/ocl/clhpp_headers/include"
	fi

	if use python; then
		mycmakeargs+=(
			-DPYTHON_EXECUTABLE="${PYTHON}"
			-DPython3_EXECUTABLE="${PYTHON}"
		)
	fi

	cmake_src_configure
}

src_install() {
	cmake_src_install

	use python && python_optimize
}
P=-
