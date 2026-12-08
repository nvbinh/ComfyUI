#!/bin/bash

COMFYUI_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$COMFYUI_DIR"

PID_FILE="$COMFYUI_DIR/.comfyui.pid"

if [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
  echo "ComfyUI is already running (PID $(cat "$PID_FILE"))."
  echo "Open http://127.0.0.1:8188 in your browser."
  exit 0
fi

if [ ! -d ".venv" ]; then
  echo "ERROR: Virtual environment not found. Run ./install.sh first."
  exit 1
fi

source .venv/bin/activate

echo "→ Starting ComfyUI..."
python main.py --lowvram &
echo $! > "$PID_FILE"

echo "→ ComfyUI started (PID $(cat "$PID_FILE"))"
echo "→ Opening http://127.0.0.1:8188 ..."

# Wait a moment then open the browser
sleep 3
open "http://127.0.0.1:8188"

echo ""
echo "Run ./stop.sh to shut it down."
