#!/usr/bin/env bash
set -euo pipefail

if [[ $(uname -s) != Linux || $(uname -m) != x86_64 ]]; then
    echo "The CUDA spconv build requires Linux x86_64." >&2
    exit 1
fi
if [[ -n ${CUDA_HOME:-} ]]; then
    export PATH="$CUDA_HOME/bin:$PATH"
fi
if ! command -v nvcc >/dev/null; then
    echo "Install the CUDA toolkit and add its bin directory to PATH or set CUDA_HOME." >&2
    exit 1
fi

cd "$(dirname "${BASH_SOURCE[0]}")/.."
uv sync --locked --python 3.10 --no-group spconv-wheel --inexact
project_python=$(uv run --no-sync python -c 'import sys; print(sys.executable)')

export CUMM_CUDA_VERSION=${CUMM_CUDA_VERSION:-12.8}
export CUMM_CUDA_ARCH_LIST=${CUMM_CUDA_ARCH_LIST:-${TORCH_CUDA_ARCH_LIST:-12.0}}
export CUMM_DISABLE_JIT=1 SPCONV_DISABLE_JIT=1

workdir=$(mktemp -d)
trap 'rm -rf -- "$workdir"' EXIT
build_python="$workdir/build/bin/python"
wheels="$workdir/wheels"
uv venv --python "$project_python" "$workdir/build"
uv pip install --python "$build_python" setuptools wheel 'pccm>=0.4.16' 'ccimport>=0.4.4' ninja pybind11 numpy sympy
export PATH="$workdir/build/bin:$PATH"
git clone --depth 1 --branch v0.7.11 https://github.com/FindDefinition/cumm.git "$workdir/cumm"
git clone --depth 1 --branch v2.3.8 https://github.com/traveller59/spconv.git "$workdir/spconv"

# Build both wheels before replacing installed packages.
uv build --wheel --no-build-isolation --python "$build_python" --out-dir "$wheels" "$workdir/cumm"
uv pip install --python "$build_python" "$wheels"/*.whl
uv build --wheel --no-build-isolation --python "$build_python" --out-dir "$wheels" "$workdir/spconv"

# Remove packages that share the new wheels' import paths.
uv pip install --dry-run --python "$project_python" "$wheels"/*.whl
uv pip uninstall --python "$project_python" spconv-cu126 spconv cumm-cu126 cumm
uv pip install --python "$project_python" "$wheels"/*.whl
"$project_python" -c "import torch; import spconv.pytorch; print('spconv source build OK', torch.cuda.get_device_name(0))"
