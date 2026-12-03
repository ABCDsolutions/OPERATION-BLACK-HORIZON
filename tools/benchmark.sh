#!/usr/bin/env bash
# Renderer/preset benchmark matrix. Run on the target machine (GTX 1650),
# not in CI: numbers from software rendering are meaningless.
#
#   tools/benchmark.sh                 # full matrix, 40 s per run
#   DURATION=20 tools/benchmark.sh     # shorter runs
#   MAP=valley tools/benchmark.sh      # the 400x400 m vertical slice map
#   MAP=slice tools/benchmark.sh       # the 60x60 m visual overhaul zone
#
# Results: one JSON per run in ~/.local/share/godot/app_userdata/Operation Black Horizon/benchmarks
# and a summary table at the end. Close other GPU-heavy apps first.
set -uo pipefail
GODOT="${GODOT:-godot}"
DURATION="${DURATION:-40}"
MAP="${MAP:-range}"
MAP_ARGS=()
[ "$MAP" = "valley" ] && MAP_ARGS=(--mission=operacion_valle_seco --seed=1)
[ "$MAP" = "slice" ] && MAP_ARGS=(--map=slice)
cd "$(dirname "$0")/.."
mkdir -p tests/_output
OUT=tests/_output/benchmark_$(date +%Y%m%d_%H%M%S).txt

for method in forward_plus mobile gl_compatibility; do
  for preset in low medium high ultra; do
    echo ">> $method / $preset"
    "$GODOT" --path . --resolution 1920x1080 --rendering-method "$method" \
      -- "${MAP_ARGS[@]}" --benchmark --preset="$preset" --duration="$DURATION" 2>/dev/null \
      | grep BENCHMARK_RESULT | tee -a "$OUT"
  done
done

echo
echo "map: $MAP"
echo "renderer          preset  avg_fps  1%low  p99_ms"
sed 's/^BENCHMARK_RESULT //' "$OUT" | python3 -c '
import sys, json
for line in sys.stdin:
    r = json.loads(line)
    print(f"{r[\"renderer\"]:<17} {r[\"preset\"]:<7} {r[\"avg_fps\"]:>7.1f} {r[\"one_percent_low_fps\"]:>6.1f} {r[\"p99_frame_ms\"]:>7.1f}")
'
echo "Raw results: $OUT"
