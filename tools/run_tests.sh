#!/usr/bin/env bash
# Runs the full headless test suite. Usage: tools/run_tests.sh [--filter=name]
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s res://tests/run_tests.gd -- --no-save "$@"
