# Copyright 2026 Benny Powers
# Distributed under the terms of the GNU General Public License v2

EAPI=8

ROCM_SKIP_GLOBALS=1
inherit cmake rocm

DESCRIPTION="Inference server for AMD GPUs and CPU: LLMs, vision, speech, image, video and 3D"
HOMEPAGE="https://codeberg.org/StillDeadcode/radiance"
# Codeberg unpacks tag archives to a version-less directory.
SRC_URI="https://codeberg.org/StillDeadcode/radiance/archive/v${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/radiance"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="~amd64"

# The kernel libraries cover these chips only (README "Hardware support"): libr4d for gfx12xx,
# libr3d for gfx110x, libhalo for gfx1151/gfx1152, libv20 for gfx906, libcdna for gfx908.
# Each library narrows RAD_GPU_TARGETS to what it serves, so a target outside this list
# simply builds no kernel library for itself.
IUSE_TARGETS=(
	gfx906 gfx908
	gfx1100 gfx1101 gfx1102 gfx1103
	gfx1151 gfx1152
	gfx1200 gfx1201
)
IUSE_TARGETS=( "${IUSE_TARGETS[@]/#/amdgpu_targets_}" )
ROCM_USEDEP_OPTFLAGS=${IUSE_TARGETS[*]/%/(-)?}
ROCM_USEDEP=${ROCM_USEDEP_OPTFLAGS// /,}
ROCM_REQUIRED_USE=" || ( ${IUSE_TARGETS[*]} )"

IUSE="+ffmpeg ${IUSE_TARGETS[*]}"
REQUIRED_USE="${ROCM_REQUIRED_USE}"

# hfget.sh (installed for runtime Hugging Face downloads) needs curl and jq;
# rad-export is a python3 script.
RDEPEND="
	>=dev-util/hip-7.2
	dev-libs/rocr-runtime
	ffmpeg? ( media-video/ffmpeg:= )
	net-misc/curl
	app-misc/jq
	>=dev-lang/python-3.10
"
DEPEND="${RDEPEND}"
BDEPEND="
	>=dev-build/cmake-3.21
	dev-build/ninja
"

src_prepare() {
	cmake_src_prepare

	# 2.10.1 fuses the routed gate_up GEMM with SiLU + FWHT-128 + int8 quantisation into the new
	# moe_gemm_q_gated op for any i8a8h cohort, but libr4d's only gated kernel (moe_gemm_i8a8_gated)
	# reads plain rotated int8 codes; the IQR trellis format also serves at i8a8h and its grouped
	# kernel is moe_gemm_iqr, so the fused band over trellis gate_up weights resolved to no kernel
	# and refused startup (qwen4-35b-a3b's iq4r containers). Restrict the fusion to plain rotated
	# int8 cohorts; the unfused moe_gemm_q + gated quantiser chain stays declared for the rest.
	# Unversioned name: larry carries it across bumps — drop only when upstream does.
	eapply "${FILESDIR}/moe-gated-trellis.patch"

	# LLVM >= 23 retyped the AMDGcn WMMA/fdot2 builtins: bf16 WMMA takes i16 vectors, f16 WMMA
	# and fdot2 take _Float16 vectors, fdot2_f32_bf16 takes i16 vectors. Several kernel-library
	# call sites still pass __bf16/__fp16 vectors; bit-cast them at the builtin. Most call sites
	# already use short/_Float16 fragment types; the rest are here. Unversioned name: larry
	# carries it across bumps. Upstream still hasn't fixed this as of 2.10.1 — drop only when
	# they do. 2.9.0 and older use the version-pinned radiance-2.9.0-... copy.
	eapply "${FILESDIR}/llvm23-kernel-wmma-fdot2.patch"
}

src_configure() {
	# CMake would otherwise enumerate the build host's cards via amdgpu-arch, which sees
	# nothing in the sandbox and silently drops the device build. The target list is the user's.
	rocm_add_sandbox

	local mycmakeargs=(
		-DRAD_WITH_HIP=ON
		-DRAD_GPU_TARGETS="${AMDGPU_TARGETS[*]}"
		-DRAD_WITH_FFMPEG=$(usex ffmpeg ON OFF)
		# The test suite wants a source tree (fixtures, recipes) and, for the gpu tier,
		# exclusive access to the cards.
		-DRAD_BUILD_TESTS=OFF
	)
	cmake_src_configure
}

src_install() {
	cmake_src_install

	# Quantisation/conversion recipes for rad-convert. Upstream installs these only into the
	# Docker image; RADIANCE_HOME defaults to /usr/share/radiance, so they belong beside it.
	insinto /usr/share/radiance
	doins -r "${S}"/data/recipes
}

pkg_postinst() {
	elog "radiance was built for GPU targets: ${AMDGPU_TARGETS[*]}"
	elog
	elog "Create a radiance.yaml (see https://codeberg.org/StillDeadcode/radiance/src/branch/main/docs/GUIDE.md)"
	elog "and run:  radiance --config radiance.yaml"
	elog
	elog "Model containers (.rad) and Hugging Face checkpoints are downloaded at runtime;"
	elog "the engine fetches Hub repos through ${EPREFIX}/usr/libexec/radiance/hfget.sh."
}
