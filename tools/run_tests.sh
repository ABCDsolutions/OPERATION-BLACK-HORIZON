#!/usr/bin/env bash
# Runs the headless test suite and fails on any engine/script error.
# Usage: tools/run_tests.sh [filter]
set -uo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
mkdir -p tests/_output
LOG=tests/_output/test_run.log

# Refresh imports and the global class cache (new class_name scripts).
if true; then
  "$GODOT" --headless --path . --import >/dev/null 2>&1 || true
fi

"$GODOT" --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd -- "${1:-}" 2>&1 | tee "$LOG"
status=${PIPESTATUS[0]}

if grep -E "SCRIPT ERROR|^ERROR:|Parse Error" "$LOG" >/dev/null; then
  echo "Engine/script errors found in log (see $LOG)"
  status=1
fi
exit $status
