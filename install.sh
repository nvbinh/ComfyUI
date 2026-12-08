#!/bin/bash
set -e

COMFYUI_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$COMFYUI_DIR"

echo "=== ComfyUI install ==="
echo "Directory: $COMFYUI_DIR"
echo ""

# 1. Virtual environment
if [ ! -d ".venv" ]; then
  echo "→ Creating virtual environment..."
  python3 -m venv .venv
else
  echo "→ Virtual environment already exists, skipping."
fi

source .venv/bin/activate

# 2. Core dependencies
echo "→ Installing ComfyUI dependencies..."
pip install --upgrade pip
pip install -r requirements.txt

# 3. ComfyUI Manager (lets you install node packs from the UI)
if [ ! -d "custom_nodes/ComfyUI-Manager" ]; then
  echo "→ Installing ComfyUI Manager..."
  git clone https://github.com/ltdrdata/ComfyUI-Manager custom_nodes/ComfyUI-Manager
  pip install -r custom_nodes/ComfyUI-Manager/requirements.txt
else
  echo "→ ComfyUI Manager already installed, skipping."
fi

# 4. LTX-Video node pack
if [ ! -d "custom_nodes/ComfyUI-LTXVideo" ]; then
  echo "→ Installing ComfyUI-LTXVideo nodes..."
  git clone https://github.com/Lightricks/ComfyUI-LTXVideo custom_nodes/ComfyUI-LTXVideo
  pip install -r custom_nodes/ComfyUI-LTXVideo/requirements.txt
else
  echo "→ ComfyUI-LTXVideo already installed, skipping."
fi

# 5. Model folders
mkdir -p models/checkpoints models/text_encoders models/vae models/loras

# 6. Download model weights (requires huggingface_hub)
pip install huggingface_hub

# Optional: set your HuggingFace token for faster downloads (no rate limit)
# Get one free at https://huggingface.co/settings/tokens
# export HF_TOKEN="hf_your_token_here"

PYTHON="$COMFYUI_DIR/.venv/bin/python"
MODEL="models/checkpoints/ltx-video-2b-v0.9.5.safetensors"
ENCODER="models/text_encoders/t5xxl_fp8_e4m3fn.safetensors"

if [ ! -f "$MODEL" ]; then
  echo ""
  echo "→ Downloading LTX-Video 2B model (~6 GB)..."
  "$PYTHON" - <<'EOF'
from huggingface_hub import hf_hub_download
hf_hub_download(repo_id="Lightricks/LTX-Video", filename="ltx-video-2b-v0.9.5.safetensors", local_dir="models/checkpoints/")
EOF
else
  echo "→ Model already downloaded, skipping."
fi

if [ ! -f "$ENCODER" ]; then
  echo ""
  echo "→ Downloading T5 encoder fp8 (~4.5 GB)..."
  "$PYTHON" - <<'EOF'
from huggingface_hub import hf_hub_download
hf_hub_download(repo_id="comfyanonymous/flux_text_encoders", filename="t5xxl_fp8_e4m3fn.safetensors", local_dir="models/text_encoders/")
EOF
else
  echo "→ T5 encoder already downloaded, skipping."
fi

echo ""
echo "=== Done! ==="
echo "Run ./start.sh to launch ComfyUI."
