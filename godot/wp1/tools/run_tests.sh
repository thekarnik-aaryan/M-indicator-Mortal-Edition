#!/usr/bin/env bash
# Runs the headless test suite. Set GODOT to the Godot 4.8 binary if it is not on PATH.
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
# Build the global class cache (class_name registry) on a fresh checkout.
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --script res://tests/run_tests.gd
