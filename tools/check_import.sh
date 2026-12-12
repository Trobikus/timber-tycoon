#!/usr/bin/env bash
# Imports the project headless and FAILS on any script/parse/load error.
# Godot's --import exits with 0 even when scripts fail to compile, so the log
# is checked explicitly. Usage: GODOT=/path/to/godot tools/check_import.sh
set -uo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
LOG="$(mktemp)"
"$GODOT" --headless --path . --import >"$LOG" 2>&1
STATUS=$?
if [ $STATUS -ne 0 ]; then
  cat "$LOG"; echo "::error::Godot import exited with $STATUS"; exit $STATUS
fi
if grep -E "SCRIPT ERROR|Parse Error|Compile Error|Failed to load|ERROR:" "$LOG"; then
  echo "::error::Godot import reported errors (see above)"; exit 1
fi
echo "Import OK"
