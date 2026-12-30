#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/vendor-inline"
mkdir -p "$scratch"
oracle="${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen latest-source checkout}"
test "$(git -C "$oracle" rev-parse HEAD)" = 15a5a018d11f59d04503b7591ce716d35f2bb565
"${RUBY:-ruby}" scripts/audit/vendor_suffix_graph.rb "$oracle" > "$scratch/suffix-source.json"
diff -u spec/fixtures/vendor/suffix_latest_productions.json "$scratch/suffix-source.json"
run_parser() {
  python3 - "$1" <<'PY'
import subprocess, sys
result = subprocess.run([sys.argv[1]], capture_output=True, text=True, timeout=30)
if result.returncode:
    sys.stderr.write(result.stdout)
    sys.stderr.write(result.stderr)
    raise SystemExit(result.returncode)
assert not result.stderr, result.stderr
sys.stdout.write(result.stdout)
PY
}
inputs=("$@")
if [[ ${#inputs[@]} == 0 ]]; then inputs=("${VENDOR_INLINE_CASES:-spec/fixtures/vendor/inline_execution.json}"); fi
cases="$scratch/cases.json"
python3 - "$cases" "${inputs[@]}" <<'PY'
import json, sys
from pathlib import Path
cases = [case for filename in sys.argv[2:] for case in json.loads(Path(filename).read_text())]
assert cases
assert len({case['name'] for case in cases}) == len(cases)
Path(sys.argv[1]).write_text(json.dumps(cases))
PY
count=$("${RUBY:-ruby}" -rjson -e 'puts JSON.parse(File.read(ARGV[0])).length' "$cases")
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} scripts/audit/vendor_inline_execution.cr -o "$scratch/probe-$frontend"
done
: > "$scratch/source-all.txt"
for ((index=0; index<count; index++)); do
  "${RUBY:-ruby}" -rjson -e 'print JSON.parse(File.read(ARGV[0])).fetch(Integer(ARGV[1])).fetch("expected")' "$cases" "$index" > "$scratch/expected-$index.txt"
  "${RUBY:-ruby}" scripts/audit/vendor_inline_execution.rb "$scratch/source-$index.c" "$oracle" "$index" - "$cases"
  "${CC:-cc}" -w "$scratch/source-$index.c" -o "$scratch/source-$index"
  run_parser "$scratch/source-$index" > "$scratch/source-$index.txt"
  diff -u "$scratch/expected-$index.txt" "$scratch/source-$index.txt"
  standalone=$("${RUBY:-ruby}" -rjson -e 'puts JSON.parse(File.read(ARGV[0]))[Integer(ARGV[1])].fetch("standalone", false)' "$cases" "$index")
  if [[ "$standalone" != true ]]; then cat "$scratch/source-$index.txt" >> "$scratch/source-all.txt"; fi
done
for frontend in default logos; do
  bundle="$scratch/bundle-$frontend.cr"
  printf 'require "../../src/lrama/runtime"\n{%% if flag?(:use_logos_generated_lexer) %%}\nrequire "logos"\n{%% end %%}\n' > "$bundle"
  for ((index=0; index<count; index++)); do
    "$scratch/probe-$frontend" "$scratch/program.cr" "$index" native "$cases"
    "$scratch/probe-$frontend" "$scratch/projection-$frontend.json" "$index" c "$cases"
    "${RUBY:-ruby}" scripts/audit/vendor_inline_execution.rb "$scratch/projected.c" "$oracle" "$index" "$scratch/projection-$frontend.json" "$cases"
    "${CC:-cc}" -w "$scratch/projected.c" -o "$scratch/projected"
    run_parser "$scratch/projected" > "$scratch/projected.txt"
    diff -u "$scratch/source-$index.txt" "$scratch/projected.txt"
    standalone=$("${RUBY:-ruby}" -rjson -e 'puts JSON.parse(File.read(ARGV[0]))[Integer(ARGV[1])].fetch("standalone", false)' "$cases" "$index")
    if [[ "$standalone" == true ]]; then
      for backend in default logos; do
        flags=()
        if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
        binary="$scratch/$frontend-$backend-$index"
        crystal build ${flags[@]+"${flags[@]}"} "$scratch/program.cr" -o "$binary"
        run_parser "$binary" > "$binary.txt"
        diff -u "$scratch/source-$index.txt" "$binary.txt"
      done
      continue
    fi
    python3 - "$bundle" "$scratch/program.cr" "$index" <<'PY'
from pathlib import Path
import sys
lines = Path(sys.argv[2]).read_text().splitlines(keepends=True)
assert lines[0].strip() == 'require "../../src/lrama/runtime"'
with Path(sys.argv[1]).open('a') as output:
    output.write(f'module VendorInlineCase{sys.argv[3]}\n')
    for line in lines[1:]:
        if line.strip() == 'require "logos"':
            continue  # Loaded once, at top level under the same compiler flag.
        assert not line.lstrip().startswith('require '), line
        output.write(line)
    output.write('\nend\n')
PY
  done
  for backend in default logos; do
    flags=()
    if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
    crystal build ${flags[@]+"${flags[@]}"} "$bundle" -o "$scratch/$frontend-$backend"
    run_parser "$scratch/$frontend-$backend" > "$scratch/$frontend-$backend.txt"
    diff -u "$scratch/source-all.txt" "$scratch/$frontend-$backend.txt"
  done
  echo "$frontend: $count generated parsers match source C with both generated lexer backends."
done
echo "$count source C controls, $((count * 2)) C action projections and $((count * 4)) native parser configurations pass."

bash spec/integration/vendor_inline_lines.sh "$scratch" "$oracle"
