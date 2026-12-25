#!/usr/bin/env bash
# Runs the headless test suite. Set GODOT to the Godot 4.8 binary if it is not on PATH.
# Fails on failed assertions AND on any engine script error: a GDScript runtime error
# aborts a test method without recording a failure, so the output is scanned for it.
set -uo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
# Build the global class cache (class_name registry) on a fresh checkout.
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
OUT="$(mktemp)"
"$GODOT" --headless --path . --script res://tests/run_tests.gd 2>&1 | tee "$OUT"
CODE=${PIPESTATUS[0]}
if grep -qE "SCRIPT ERROR|Parse Error" "$OUT"; then
    echo "FAILED: the engine reported script errors (see above); a test method was aborted."
    CODE=1
fi
rm -f "$OUT"
exit "$CODE"
