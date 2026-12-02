#!/usr/bin/env bash
# Exports the Linux x86_64 release build and runs a smoke test on it.
# Needs the official Godot 4.5.1 export templates in
#   ~/.local/share/godot/export_templates/4.5.1.stable/
# (Editor: Editor > Manage Export Templates > Download, or the .tpz from the
#  official GitHub release, checked against its SHA512-SUMS.txt.)
#
#   tools/export_linux.sh            # export + smoke test
#   SMOKE=0 tools/export_linux.sh    # export only
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
OUT=build/linux/OperationBlackHorizon.x86_64
mkdir -p build/linux

"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Linux" "$OUT" 2>&1 | tee build/linux/export.log
test -x "$OUT" && test -f "${OUT%.x86_64}.pck"
ls -la build/linux

if [ "${SMOKE:-1}" = "1" ]; then
  # Short benchmark on both maps: loads, renders, quits by itself.
  RUN=("$OUT")
  if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then
    RUN=(xvfb-run -a -s "-screen 0 1280x720x24" "$OUT")
  fi
  for args in "--benchmark --duration=5" "--mission=operacion_valle_seco --seed=1 --benchmark --duration=5"; do
    log=$("${RUN[@]}" --resolution 1280x720 -- $args 2>&1 || true)
    echo "$log" | grep -E "BENCHMARK_RESULT|SCRIPT ERROR" || true
    if echo "$log" | grep -q "SCRIPT ERROR"; then
      echo "Smoke test failed: script errors ($args)"; exit 1
    fi
    echo "$log" | grep -q BENCHMARK_RESULT || { echo "Smoke test failed: no result ($args)"; exit 1; }
  done
  echo "Smoke test OK"
fi
