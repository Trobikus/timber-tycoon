#!/usr/bin/env bash
# Imports the project (failing on script errors) and runs the headless test suite.
# Usage: GODOT=/path/to/godot tools/run_tests.sh [--filter=name]
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
GODOT="$GODOT" tools/check_import.sh
"$GODOT" --headless --path . -s res://tests/run_tests.gd -- --no-save "$@"
