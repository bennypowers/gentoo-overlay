# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit git-r3 python-single-r1

DESCRIPTION="OmniSVG: end-to-end multimodal SVG generation from text and images"
HOMEPAGE="https://github.com/OmniSVG/OmniSVG"
EGIT_REPO_URI="https://github.com/OmniSVG/OmniSVG.git"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS=""
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

# Upstream ships no tags/releases and no Python packaging metadata
# (no pyproject.toml/setup.py), so this is a live ebuild that installs
# the source tree and wraps inference.py in /usr/bin/omnisvg.
#
# Not packaged:
#   - The Gradio demo (app.py): dev-python/gradio exists nowhere in
#     ::gentoo or ::guru.
#   - metrics/ and deepsvg/gui/: need hpsv2, pytorch_lightning, kivy,
#     cv2, clip etc. (research/eval-only code, outside requirements.txt).

RDEPEND="
	${PYTHON_DEPS}
	$(python_gen_cond_dep '
		dev-python/einops[${PYTHON_USEDEP}]
		dev-python/ipython[${PYTHON_USEDEP}]
		dev-python/networkx[${PYTHON_USEDEP}]
		dev-python/numpy[${PYTHON_USEDEP}]
		dev-python/pillow[${PYTHON_USEDEP}]
		dev-python/pyyaml[${PYTHON_USEDEP}]
		dev-python/shapely[${PYTHON_USEDEP}]
		media-gfx/cairosvg[${PYTHON_USEDEP}]
	')
	dev-python/qwen-vl-utils[${PYTHON_SINGLE_USEDEP}]
	sci-ml/accelerate[${PYTHON_SINGLE_USEDEP}]
	sci-ml/huggingface_hub[${PYTHON_SINGLE_USEDEP}]
	sci-ml/pytorch[${PYTHON_SINGLE_USEDEP}]
	sci-ml/torchvision[${PYTHON_SINGLE_USEDEP}]
	sci-ml/transformers[${PYTHON_SINGLE_USEDEP}]
"
# decoder.py loads Qwen2.5-VL with device_map="auto", which transformers
# hard-requires accelerate for. transformers only pulls it under its own
# `torch` USE flag (off here), and upstream's requirements.txt predates
# that, so declare it explicitly or depclean eats it (2026-12-12: missing
# accelerate made omnisvg-server exit prematurely at model load).
DEPEND="${RDEPEND}"

PATCHES=(
	# moviepy/IPython are display/extras-only; don't hard-require them
	"${FILESDIR}"/${P}-optional-heavy-imports.patch
	# let the CLI find the installed config.yaml from any cwd
	"${FILESDIR}"/${P}-config-env-override.patch
)

pkg_setup() {
	python-single-r1_pkg_setup
}

src_install() {
	insinto /usr/share/${PN}
	doins -r deepsvg decoder.py tokenizer.py inference.py config.yaml
	# Kivy-based sketching GUI; needs kivy, not packaged
	rm -rf "${ED}"/usr/share/${PN}/deepsvg/gui || die
	find "${ED}"/usr/share/${PN} -name '__pycache__' -type d -exec rm -rf {} + || true

	newbin "${FILESDIR}"/omnisvg-cli omnisvg
	python_fix_shebang "${ED}"/usr/bin/omnisvg

	dodoc README.md
}

pkg_postinst() {
	einfo "omnisvg needs model weights, downloaded on first run or via:"
	einfo "  hf download OmniSVG/OmniSVG1.1_8B   (17.2 GB)"
	einfo "  hf download OmniSVG/OmniSVG1.1_4B   (7.7 GB)"
	einfo "  hf download Qwen/Qwen2.5-VL-7B-Instruct"
	einfo ""
	einfo "Example:"
	einfo "  omnisvg --task text-to-svg --input prompts.txt --output ./out"
	einfo ""
	einfo "The Gradio demo (app.py) is not packaged; see ${HOMEPAGE}."
}
