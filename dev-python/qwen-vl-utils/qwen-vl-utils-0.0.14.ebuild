# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{10..14} )
DISTUTILS_SINGLE_IMPL=1
DISTUTILS_USE_PEP517=hatchling

inherit distutils-r1 pypi python-single-r1

DESCRIPTION="Qwen Vision Language Model utils - PyTorch"
HOMEPAGE="
	https://github.com/QwenLM/Qwen2-VL/tree/main/qwen-vl-utils
	https://pypi.org/project/qwen-vl-utils/
"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="~amd64"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

# Upstream declares a PyAV dependency that the code never imports;
# the patch drops it so we don't drag in PyAV/ffmpeg machinery.
PATCHES=(
	"${FILESDIR}"/${P}-drop-unused-av-dep.patch
)

RDEPEND="
	$(python_gen_cond_dep '
		dev-python/numpy[${PYTHON_USEDEP}]
		dev-python/packaging[${PYTHON_USEDEP}]
		dev-python/pillow[${PYTHON_USEDEP}]
		dev-python/requests[${PYTHON_USEDEP}]
	')
	sci-ml/pytorch[${PYTHON_SINGLE_USEDEP}]
	sci-ml/torchvision[${PYTHON_SINGLE_USEDEP}]
"
DEPEND="${RDEPEND}"

pkg_setup() {
	python-single-r1_pkg_setup
}
