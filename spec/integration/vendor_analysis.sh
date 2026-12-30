#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/vendor-analysis"
mkdir -p "$scratch"
oracle="${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen latest-source checkout}"
ruby scripts/audit/vendor_analysis.rb "$oracle" > "$scratch/source-reports.jsonl"
run_parser() {
  python3 - "$1" <<'PY'
import subprocess, sys
result = subprocess.run([sys.argv[1]], capture_output=True, text=True, timeout=30)
assert result.returncode == 0, (result.returncode, result.stdout, result.stderr)
assert not result.stderr, result.stderr
sys.stdout.write(result.stdout)
PY
}
count=$(ruby -rjson -e 'puts JSON.parse(File.read(ARGV[0])).length' spec/fixtures/vendor/analysis/execution.json)
test "$count" -gt 0
: > "$scratch/source-all.txt"
for ((index=0; index<count; index++)); do
  ruby scripts/audit/vendor_analysis_execution.rb "$scratch/source-$index.c" "$oracle" "$index"
  "${CC:-cc}" -w "$scratch/source-$index.c" -o "$scratch/source-$index"
  run_parser "$scratch/source-$index" >> "$scratch/source-all.txt"
done
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_analysis.cr > "$scratch/$frontend-reports.jsonl"
  diff -u "$scratch/source-reports.jsonl" "$scratch/$frontend-reports.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_analysis_execution.cr -- "$scratch/program-$frontend.cr"
  for backend in default logos; do
    flags=()
    if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
    crystal build ${flags[@]+"${flags[@]}"} "$scratch/program-$frontend.cr" -o "$scratch/$frontend-$backend"
    run_parser "$scratch/$frontend-$backend" > "$scratch/$frontend-$backend.txt"
    diff -u "$scratch/source-all.txt" "$scratch/$frontend-$backend.txt"
  done
  echo "$frontend: four exact reports/relation maps and $count generated parser cases match frozen source with both lexer backends."
done
echo "$count source C parsers and $((count * 4)) native parser configurations pass (both keep-unreachable policies, parser reuse)."
