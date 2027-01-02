#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/vendor-context"
mkdir -p "$scratch"
oracle="${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}"
"${RUBY:-ruby}" scripts/audit/vendor_context.rb "$oracle" > "$scratch/source.jsonl"
diff -u spec/fixtures/vendor/context/oracle.jsonl "$scratch/source.jsonl"
"${RUBY:-ruby}" scripts/audit/vendor_context.rb "$oracle" --coverage > "$scratch/source-coverage.json"
"${RUBY:-ruby}" scripts/audit/vendor_context.rb "$oracle" --dominance > "$scratch/dominance-source.jsonl"
diff -u spec/fixtures/vendor/context/dominance.jsonl "$scratch/dominance-source.jsonl"
run_parser() {
  python3 - "$1" <<'PYRUN'
import subprocess,sys
result=subprocess.run([sys.argv[1]],capture_output=True,text=True,timeout=30)
assert result.returncode==0,(result.returncode,result.stdout,result.stderr)
assert not result.stderr,result.stderr
sys.stdout.write(result.stdout)
PYRUN
}
python3 scripts/audit/vendor_context_cases.py "$scratch/execution.json"
: > "$scratch/source.txt"
for index in {0..7}; do
  "${RUBY:-ruby}" scripts/audit/vendor_analysis_execution.rb "$scratch/source-$index.c" "$oracle" "$index" "$scratch/execution.json"
  "${CC:-cc}" -w "$scratch/source-$index.c" -o "$scratch/source-$index"
  run_parser "$scratch/source-$index" >> "$scratch/source.txt"
done
diff -u "$scratch/execution.json.source" "$scratch/source.txt"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_context.cr > "$scratch/$frontend.jsonl"
  diff -u "$scratch/source.jsonl" "$scratch/$frontend.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_context.cr -- --dominance > "$scratch/dominance-$frontend.jsonl"
  diff -u "$scratch/dominance-source.jsonl" "$scratch/dominance-$frontend.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_analysis_execution.cr -- "$scratch/program-$frontend.cr" "$scratch/execution.json"
  for backend in default logos; do
    generated_flags=()
    if [[ "$backend" == logos ]]; then generated_flags=(-Duse_logos_generated_lexer); fi
    crystal build ${generated_flags[@]+"${generated_flags[@]}"} "$scratch/program-$frontend.cr" -o "$scratch/$frontend-$backend"
    run_parser "$scratch/$frontend-$backend" > "$scratch/$frontend-$backend.txt"
    diff -u "$scratch/execution.json.native" "$scratch/$frontend-$backend.txt"
  done
  echo "$frontend: 416 complete context table/default/decoded/runtime observations plus 1,024 dominance observations match frozen source; generated statuses match exact source/native expectations."
done
echo "Eight source C and 32 native generated configurations: 40 common parse results and four explicit native insertion-recovery boundaries per frontend/backend, including parser reuse."
