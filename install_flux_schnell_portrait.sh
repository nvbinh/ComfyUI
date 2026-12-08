#!/bin/bash
# ============================================================
# install_flux_schnell_portrait.sh
# Sets up Flux Schnell for portrait generation in ComfyUI.
# Safe to re-run — skips anything already downloaded/installed.
# Usage: bash ~/Documents/Founder/ComfyUI/install_flux_schnell_portrait.sh
# ============================================================

set -euo pipefail

COMFY="$HOME/Documents/Founder/ComfyUI"
HF_TOKEN="${HF_TOKEN:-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}"   # ← paste your token here if not set in ~/.zshrc
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

ok()   { echo -e "${GREEN}✅ $1${NC}"; }
skip() { echo -e "${YELLOW}⏭️  $1 (already exists)${NC}"; }
info() { echo -e "   $1"; }
err()  { echo -e "${RED}❌ $1${NC}"; }

echo ""
echo "============================================"
echo " Flux Schnell Portrait — ComfyUI installer"
echo "============================================"
echo ""

# ── 1. Verify ComfyUI root ───────────────────────────────────
if [ ! -d "$COMFY" ]; then
  err "ComfyUI not found at $COMFY"
  echo "   Edit the COMFY variable at the top of this script."
  exit 1
fi
ok "ComfyUI found at $COMFY"

# ── 2. Create model directories ──────────────────────────────
for dir in \
  "$COMFY/models/checkpoints/FLUX1" \
  "$COMFY/models/clip" \
  "$COMFY/models/text_encoders" \
  "$COMFY/models/vae" \
  "$COMFY/aistock_workflows"
do
  mkdir -p "$dir"
done
ok "Model directories ready"

# ── 3. Download helper (skips if file exists and is > 1 MB) ──
download() {
  local url="$1"
  local dest="$2"
  local label="$3"
  local token="${HF_TOKEN:-}"
  if [ -f "$dest" ] && [ "$(wc -c < "$dest")" -gt 1048576 ]; then
    skip "$label"
  else
    echo "⬇️  Downloading $label..."
    local curl_args=(-L --http1.1 --progress-bar --retry 5 --retry-delay 10 --retry-all-errors -o "$dest")
    [ -n "$token" ] && curl_args+=(--header "Authorization: Bearer $token")
    if curl "${curl_args[@]}" "$url"; then
      # Verify file is large enough (not an error page)
      local size
      size=$(wc -c < "$dest" 2>/dev/null || echo 0)
      if [ "$size" -gt 1048576 ]; then
        ok "$label downloaded"
      else
        err "$label — download looks incomplete ($size bytes). Set HF_TOKEN and retry."
        rm -f "$dest"
      fi
    else
      err "$label — download failed (HTTP error). Set HF_TOKEN=your_token and retry."
      rm -f "$dest"
    fi
  fi
}

# ── 4. Models ────────────────────────────────────────────────
echo ""
echo "--- Models ---"

# 4a. Flux Schnell FP8 checkpoint (~8 GB via Comfy-Org)
download \
  "https://huggingface.co/Comfy-Org/flux1-schnell/resolve/main/flux1-schnell-fp8.safetensors" \
  "$COMFY/models/checkpoints/FLUX1/flux1-schnell-fp8.safetensors" \
  "flux1-schnell-fp8.safetensors (Flux Schnell model, ~8 GB)"

# 4b. T5 text encoder FP8 (~4.6 GB) — shared with LTX-Video
download \
  "https://huggingface.co/comfyanonymous/flux_text_encoders/resolve/main/t5xxl_fp8_e4m3fn.safetensors" \
  "$COMFY/models/text_encoders/t5xxl_fp8_e4m3fn.safetensors" \
  "t5xxl_fp8_e4m3fn.safetensors (T5 text encoder, ~4.6 GB)"

# 4c. CLIP-L text encoder (~250 MB)
download \
  "https://huggingface.co/comfyanonymous/flux_text_encoders/resolve/main/clip_l.safetensors" \
  "$COMFY/models/clip/clip_l.safetensors" \
  "clip_l.safetensors (CLIP encoder, ~250 MB)"

# 4d. VAE (~335 MB)
download \
  "https://huggingface.co/black-forest-labs/FLUX.1-schnell/resolve/main/ae.safetensors" \
  "$COMFY/models/vae/ae.safetensors" \
  "ae.safetensors (VAE, ~335 MB)"

# ── 5. Python packages ───────────────────────────────────────
echo ""
echo "--- Python packages ---"
# Find the ComfyUI venv (tries .venv first, then venv)
if [ -f "$COMFY/.venv/bin/pip" ]; then
  PIP="$COMFY/.venv/bin/pip"
elif [ -f "$COMFY/venv/bin/pip" ]; then
  PIP="$COMFY/venv/bin/pip"
else
  skip "Python packages (no ComfyUI venv found — skipping)"
  PIP=""
fi

if [ -n "$PIP" ]; then
  for pkg in "torch" "torchvision" "transformers" "accelerate" "safetensors" "Pillow"; do
    if $PIP show "$pkg" &>/dev/null 2>&1; then
      skip "$pkg"
    else
      echo "📦 Installing $pkg..."
      $PIP install -q "$pkg"
      ok "$pkg installed"
    fi
  done
fi

# ── 6. Write workflow JSON ───────────────────────────────────
echo ""
echo "--- Workflow ---"
WORKFLOW="$COMFY/aistock_workflows/flux_schnell_portrait.json"
cat > "$WORKFLOW" << 'WFJSON'
{
  "1": {
    "class_type": "CheckpointLoaderSimple",
    "inputs": {
      "ckpt_name": "FLUX1/flux1-schnell-fp8.safetensors"
    }
  },
  "2": {
    "class_type": "DualCLIPLoader",
    "inputs": {
      "clip_name1": "t5xxl_fp8_e4m3fn.safetensors",
      "clip_name2": "clip_l.safetensors",
      "type": "flux"
    }
  },
  "3": {
    "class_type": "VAELoader",
    "inputs": {
      "vae_name": "ae.safetensors"
    }
  },
  "4": {
    "class_type": "CLIPTextEncode",
    "inputs": {
      "text": "{{POSITIVE_PROMPT}}",
      "clip": ["2", 0]
    }
  },
  "5": {
    "class_type": "EmptyLatentImage",
    "inputs": {
      "width": 512,
      "height": 768,
      "batch_size": 1
    }
  },
  "6": {
    "class_type": "KSampler",
    "inputs": {
      "model": ["1", 0],
      "positive": ["4", 0],
      "negative": ["7", 0],
      "latent_image": ["5", 0],
      "seed": 0,
      "steps": 4,
      "cfg": 1.0,
      "sampler_name": "euler",
      "scheduler": "simple",
      "denoise": 1.0
    }
  },
  "7": {
    "class_type": "CLIPTextEncode",
    "inputs": {
      "text": "",
      "clip": ["2", 0]
    }
  },
  "8": {
    "class_type": "VAEDecode",
    "inputs": {
      "samples": ["6", 0],
      "vae": ["3", 0]
    }
  },
  "9": {
    "class_type": "SaveImage",
    "inputs": {
      "images": ["8", 0],
      "filename_prefix": "portrait"
    }
  }
}
WFJSON
ok "flux_schnell_portrait.json written to aistock_workflows/"

# ── 7. Summary ───────────────────────────────────────────────
echo ""
echo "============================================"
echo " Installation summary"
echo "============================================"
check_file() {
  if [ -f "$1" ]; then
    local size
    size=$(du -sh "$1" 2>/dev/null | cut -f1)
    ok "$2 ($size)"
  else
    err "$2 — MISSING at $1"
  fi
}
check_file "$COMFY/models/checkpoints/FLUX1/flux1-schnell-fp8.safetensors" "Flux Schnell FP8 checkpoint"
check_file "$COMFY/models/text_encoders/t5xxl_fp8_e4m3fn.safetensors"       "T5 text encoder (FP8)"
check_file "$COMFY/models/clip/clip_l.safetensors"                           "CLIP-L encoder"
check_file "$COMFY/models/vae/ae.safetensors"                                "VAE"
check_file "$COMFY/aistock_workflows/flux_schnell_portrait.json"             "Portrait workflow JSON"

echo ""
echo "Next steps:"
echo "  1. Restart ComfyUI (stop & start ./start.sh)"
echo "  2. In Share Studio → add character → select 'Flux Schnell Portrait' workflow"
echo "  3. Click 'Generate portrait'"
echo ""
