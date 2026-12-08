#!/bin/bash

COMFYUI_DIR="$(cd "$(dirname "$0")" && pwd)"
PID_FILE="$COMFYUI_DIR/.comfyui.pid"

if [ ! -f "$PID_FILE" ]; then
  echo "No PID file found — ComfyUI may not be running."
  exit 0
fi

PID=$(cat "$PID_FILE")

if kill -0 "$PID" 2>/dev/null; then
  echo "→ Stopping ComfyUI (PID $PID)..."
  kill "$PID"
  rm "$PID_FILE"
  echo "→ Stopped."
else
  echo "ComfyUI is not running (stale PID file removed)."
  rm "$PID_FILE"
fi
