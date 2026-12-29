#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/vendor-inline"
mkdir -p "$scratch"
oracle="${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen latest-source checkout}"
test "$(git -C "$oracle" rev-parse HEAD)" = 15a5a018d11f59d04503b7591ce716d35f2bb565
run_parser() {
  python3 - "$1" <<'PY'
import subprocess, sys
result = subprocess.run([sys.argv[1]], capture_output=True, text=True, timeout=30, check=True)
assert not result.stderr, result.stderr
sys.stdout.write(result.stdout)
PY
}
cases="${VENDOR_INLINE_CASES:-spec/fixtures/vendor/inline_execution.json}"
count=$("${RUBY:-ruby}" -rjson -e 'puts JSON.parse(File.read(ARGV[0])).length' "$cases")
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} scripts/audit/vendor_inline_execution.cr -o "$scratch/probe-$frontend"
done
for ((index=0; index<count; index++)); do
"${RUBY:-ruby}" -rjson -e 'print JSON.parse(File.read(ARGV[0])).fetch(Integer(ARGV[1])).fetch("expected")' "$cases" "$index" > "$scratch/expected.txt"
"${RUBY:-ruby}" scripts/audit/vendor_inline_execution.rb "$scratch/source.c" "$oracle" "$index" - "$cases"
"${CC:-cc}" -w "$scratch/source.c" -o "$scratch/source"
run_parser "$scratch/source" > "$scratch/source.txt"
diff -u "$scratch/expected.txt" "$scratch/source.txt"
for frontend in default logos; do
  "$scratch/probe-$frontend" "$scratch/program.cr" "$index" native "$cases"
  "$scratch/probe-$frontend" "$scratch/projection-$frontend.json" "$index" c "$cases"
  "${RUBY:-ruby}" scripts/audit/vendor_inline_execution.rb "$scratch/projected.c" "$oracle" "$index" "$scratch/projection-$frontend.json" "$cases"
  "${CC:-cc}" -w "$scratch/projected.c" -o "$scratch/projected"
  run_parser "$scratch/projected" > "$scratch/projected.txt"
  diff -u "$scratch/source.txt" "$scratch/projected.txt"
  for backend in default logos; do
    generated_flags=()
    if [[ "$backend" == logos ]]; then generated_flags=(-Duse_logos_generated_lexer); fi
    crystal build ${generated_flags[@]+"${generated_flags[@]}"} "$scratch/program.cr" -o "$scratch/$frontend-$backend"
    run_parser "$scratch/$frontend-$backend" > "$scratch/$frontend-$backend.txt"
    diff -u "$scratch/source.txt" "$scratch/$frontend-$backend.txt"
  done
done
echo "$("${RUBY:-ruby}" -rjson -e 'puts JSON.parse(File.read(ARGV[0])).fetch(Integer(ARGV[1])).fetch("name")' "$cases" "$index"): source C, two native C projections and four Crystal configurations pass."
done
