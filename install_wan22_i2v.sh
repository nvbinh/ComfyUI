#!/bin/bash
# ============================================================
# install_wan22_i2v.sh
# Installs Wan 2.2 Image-to-Video models for ComfyUI.
# Safe to re-run — skips anything already downloaded.
# Usage: bash ~/Documents/Founder/ComfyUI/install_wan22_i2v.sh
# ============================================================

set -euo pipefail

COMFY="$HOME/Documents/Founder/ComfyUI"
HF_TOKEN="${HF_TOKEN:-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}"
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
NC='\033[0m'

ok()   { echo -e "${GREEN}✅ $1${NC}"; }
skip() { echo -e "${YELLOW}⏭️  $1 (already exists)${NC}"; }
info() { echo -e "${CYAN}   $1${NC}"; }
err()  { echo -e "${RED}❌ $1${NC}"; }

echo ""
echo "============================================"
echo " Wan 2.2 Image-to-Video — ComfyUI installer"
echo " For 24GB Apple Silicon Mac"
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
mkdir -p \
  "$COMFY/models/diffusion_models/Wan2.2" \
  "$COMFY/models/text_encoders" \
  "$COMFY/models/vae"
ok "Model directories ready"

# ── 3. Download helper (skips if file exists and is > 1 MB) ──
download() {
  local url="$1"
  local dest="$2"
  local label="$3"
  if [ -f "$dest" ] && [ "$(wc -c < "$dest")" -gt 1048576 ]; then
    skip "$label"
  else
    echo "⬇️  Downloading $label..."
    info "Destination: $dest"
    local curl_args=(-L --http1.1 --progress-bar --retry 5 --retry-delay 10 --retry-all-errors -o "$dest")
    [ -n "$HF_TOKEN" ] && curl_args+=(--header "Authorization: Bearer $HF_TOKEN")
    if curl "${curl_args[@]}" "$url"; then
      local size
      size=$(wc -c < "$dest" 2>/dev/null || echo 0)
      if [ "$size" -gt 1048576 ]; then
        ok "$label downloaded"
      else
        err "$label — download looks incomplete ($size bytes). Check HF_TOKEN and retry."
        rm -f "$dest"
      fi
    else
      err "$label — download failed. Check your internet connection and retry."
      rm -f "$dest"
    fi
  fi
}

# ── 4. Check what's already installed ───────────────────────
echo ""
echo "--- Checking existing models ---"
check_file() {
  if [ -f "$1" ]; then
    local size
    size=$(du -sh "$1" 2>/dev/null | cut -f1)
    ok "$2 ($size)"
    return 0
  else
    info "$2 — not found, will download"
    return 1
  fi
}

check_file "$COMFY/models/text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors" "UMT5-XXL FP8 text encoder" || true
check_file "$COMFY/models/vae/wan_2.1_vae.safetensors"                           "Wan 2.1 VAE"               || true
check_file "$COMFY/models/diffusion_models/Wan2.2/wan2.2_i2v_high_noise_14B_fp8_scaled.safetensors" "Wan 2.2 i2v high noise FP8" || true
check_file "$COMFY/models/diffusion_models/Wan2.2/wan2.2_i2v_low_noise_14B_fp8_scaled.safetensors"  "Wan 2.2 i2v low noise FP8"  || true

# ── 5. Download models ───────────────────────────────────────
echo ""
echo "--- Downloading missing models ---"

# 5a. UMT5-XXL text encoder FP8 (~5 GB) — shared by all Wan 2.x models
download \
  "https://huggingface.co/Comfy-Org/Wan_2.1_ComfyUI_repackaged/resolve/main/split_files/text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors" \
  "$COMFY/models/text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors" \
  "umt5_xxl_fp8_e4m3fn_scaled.safetensors (UMT5-XXL text encoder, ~5 GB)"

# 5b. Wan 2.1 VAE (~1 GB) — shared by Wan 2.1 and 2.2
download \
  "https://huggingface.co/Comfy-Org/Wan_2.1_ComfyUI_repackaged/resolve/main/split_files/vae/wan_2.1_vae.safetensors" \
  "$COMFY/models/vae/wan_2.1_vae.safetensors" \
  "wan_2.1_vae.safetensors (Wan VAE, ~1 GB)"

# 5c. Wan 2.2 i2v high noise FP8 (~14.3 GB)
download \
  "https://huggingface.co/Comfy-Org/Wan_2.2_ComfyUI_Repackaged/resolve/main/split_files/diffusion_models/wan2.2_i2v_high_noise_14B_fp8_scaled.safetensors" \
  "$COMFY/models/diffusion_models/Wan2.2/wan2.2_i2v_high_noise_14B_fp8_scaled.safetensors" \
  "wan2.2_i2v_high_noise_14B_fp8_scaled.safetensors (14.3 GB)"

# 5d. Wan 2.2 i2v low noise FP8 (~14.3 GB)
download \
  "https://huggingface.co/Comfy-Org/Wan_2.2_ComfyUI_Repackaged/resolve/main/split_files/diffusion_models/wan2.2_i2v_low_noise_14B_fp8_scaled.safetensors" \
  "$COMFY/models/diffusion_models/Wan2.2/wan2.2_i2v_low_noise_14B_fp8_scaled.safetensors" \
  "wan2.2_i2v_low_noise_14B_fp8_scaled.safetensors (14.3 GB)"

# ── 6. Final summary ─────────────────────────────────────────
echo ""
echo "============================================"
echo " Installation summary"
echo "============================================"
check_file "$COMFY/models/text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors" "UMT5-XXL FP8 text encoder (~5 GB)"
check_file "$COMFY/models/vae/wan_2.1_vae.safetensors"                           "Wan 2.1 VAE (~1 GB)"
check_file "$COMFY/models/diffusion_models/Wan2.2/wan2.2_i2v_high_noise_14B_fp8_scaled.safetensors" "Wan 2.2 i2v high noise FP8 (~14.3 GB)"
check_file "$COMFY/models/diffusion_models/Wan2.2/wan2.2_i2v_low_noise_14B_fp8_scaled.safetensors"  "Wan 2.2 i2v low noise FP8 (~14.3 GB)"

echo ""
echo "Total: ~35 GB"
echo ""
echo "Next steps:"
echo "  1. Restart ComfyUI (stop & start ./start.sh)"
echo "  2. Open ComfyUI → load blueprint 'Image to Video (Wan 2.2).json'"
echo "  3. Drop one of your Wren portrait images → run → check quality"
echo "  4. If it looks good, let Claude know to integrate it into Share Studio"
echo ""
