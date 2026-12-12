#!/usr/bin/env bash
# Renders the prototype under a virtual display and writes PNGs to docs/screenshots.
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --path . --audio-driver Dummy \
  --rendering-driver opengl3 -s res://tools/capture_screenshots.gd -- --no-save --out=docs/screenshots
