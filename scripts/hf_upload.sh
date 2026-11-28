#!/bin/bash
# Resumable upload to the Hub. Set HF_TOKEN in the environment.
#   HF_TOKEN=... uv run --locked bash scripts/hf_upload.sh release jwang771/3d-world-simulator checkpoints
set -euo pipefail
SRC=${1:?local dir}; REPO=${2:?repo id}; DEST=${3:-}; TYPE=dataset
[ "${4:-}" = --type ] && TYPE=${5:?dataset or model}
[ -n "${HF_TOKEN:-}" ] || { echo "set HF_TOKEN=<write token> in the command"; exit 1; }
echo "[hf] $SRC -> https://huggingface.co/$([ "$TYPE" = dataset ] && echo datasets/)$REPO/tree/main/$DEST"
exec hf upload "$REPO" "$SRC" "$DEST" --repo-type "$TYPE"
