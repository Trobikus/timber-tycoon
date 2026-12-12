#!/usr/bin/env bash
# Exports the Windows build (x86_64, PCK embedded in the .exe) to build/windows.
# Needs the Godot 4.8 export template windows_release_x86_64.exe in Godot's
# template folder. Usage: GODOT=/path/to/godot tools/export_windows.sh
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
OUT="build/windows/TimberTycoon.exe"
mkdir -p build/windows
rm -f "$OUT"
LOG="$(mktemp)"
"$GODOT" --headless --path . --export-release "Windows Desktop" "$OUT" >"$LOG" 2>&1 || { cat "$LOG"; exit 1; }
if grep -E "SCRIPT ERROR|ERROR:" "$LOG"; then
  echo "::error::Windows export reported errors"; exit 1
fi
[ -s "$OUT" ] || { cat "$LOG"; echo "::error::Windows export produced no file"; exit 1; }
# Smoke test: run the game from the PCK embedded in the .exe for 300 frames.
SMOKE="$(mktemp)"
timeout 120 "$GODOT" --headless --main-pack "$OUT" --quit-after 300 >"$SMOKE" 2>&1 || { cat "$SMOKE"; echo "::error::Smoke test failed"; exit 1; }
if grep -E "SCRIPT ERROR|ERROR:" "$SMOKE"; then
  echo "::error::Smoke test reported errors"; exit 1
fi
echo "Exported $OUT ($(( $(stat -c %s "$OUT") / 1024 / 1024 )) MB), smoke test OK"
