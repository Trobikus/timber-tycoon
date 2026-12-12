#!/usr/bin/env bash
# Exports the Web build (single-threaded, no special server headers needed)
# to build/web and prints the download sizes. Needs the Godot 4.8 export
# templates (web_nothreads_release.zip) in Godot's template folder.
# Usage: GODOT=/path/to/godot tools/export_web.sh
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
mkdir -p build/web
LOG="$(mktemp)"
"$GODOT" --headless --path . --export-release "Web" build/web/index.html >"$LOG" 2>&1 || { cat "$LOG"; exit 1; }
if grep -E "SCRIPT ERROR|ERROR:" "$LOG"; then
  echo "::error::Web export reported errors"; exit 1
fi
[ -s build/web/index.wasm ] && [ -s build/web/index.pck ] || { cat "$LOG"; echo "::error::Web export produced no files"; exit 1; }
echo "| Datei | Größe | gzip |"
echo "|---|---|---|"
for f in index.wasm index.pck index.js index.html; do
  printf "| %s | %s KB | %s KB |\n" "$f" "$(( $(stat -c %s build/web/$f) / 1024 ))" "$(( $(gzip -9 -c build/web/$f | wc -c) / 1024 ))"
done
