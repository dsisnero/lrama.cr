#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/vendor-tables"
mkdir -p "$scratch"
oracle="${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}"
"${RUBY:-ruby}" scripts/audit/vendor_tables.rb "$oracle" > "$scratch/source.jsonl"
"${RUBY:-ruby}" scripts/audit/vendor_tables.rb "$oracle" --metadata spec/fixtures/vendor/tables/metadata.y > "$scratch/metadata.json"
diff -u spec/fixtures/vendor/tables/metadata_expected.json "$scratch/metadata.json"
python3 scripts/audit/vendor_tables_cases.py "$scratch/execution.json"
count=$("${RUBY:-ruby}" -rjson -e 'puts JSON.parse(File.read(ARGV[0])).length' "$scratch/execution.json")
test "$count" -eq 80
run_parser() {
  python3 - "$1" <<'PY'
import subprocess, sys
result = subprocess.run([sys.argv[1]], capture_output=True, text=True, timeout=30)
assert result.returncode == 0, (result.returncode, result.stdout, result.stderr)
assert not result.stderr, result.stderr
sys.stdout.write(result.stdout)
PY
}
: > "$scratch/source-all.txt"
for ((index=0; index<count; index++)); do
  "${RUBY:-ruby}" scripts/audit/vendor_analysis_execution.rb "$scratch/source-$index.c" "$oracle" "$index" "$scratch/execution.json"
  "${CC:-cc}" -w "$scratch/source-$index.c" -o "$scratch/source-$index"
  run_parser "$scratch/source-$index" >> "$scratch/source-all.txt"
done
python3 - "$scratch/execution.json" "$scratch/source-all.txt" <<'PYTHON'
import json, sys
from pathlib import Path
cases = json.loads(Path(sys.argv[1]).read_text())
values = [int(line) for line in Path(sys.argv[2]).read_text().splitlines()]
offset = 0
for case in cases:
    count = len(case['inputs'])
    statuses = values[offset:offset + count]
    assert len(statuses) == count and set(statuses) == {0, 1}, (case['name'], statuses)
    assert statuses[0] == statuses[-1] == 0, (case['name'], statuses)
    offset += count
assert offset == len(values)
PYTHON
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_tables.cr > "$scratch/$frontend.jsonl"
  diff -u "$scratch/source.jsonl" "$scratch/$frontend.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_analysis_execution.cr -- "$scratch/program-$frontend.cr" "$scratch/execution.json"
  for backend in default logos; do
    flags=()
    if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
    crystal build ${flags[@]+"${flags[@]}"} "$scratch/program-$frontend.cr" -o "$scratch/$frontend-$backend"
    run_parser "$scratch/$frontend-$backend" > "$scratch/$frontend-$backend.txt"
    diff -u "$scratch/source-all.txt" "$scratch/$frontend-$backend.txt"
  done
  echo "$frontend: $count complete matrices/layouts/metadata and parser cases match frozen source with both lexer backends."
done
echo "$count source C parsers and $((count * 4)) native configurations pass (LALR/IELR, retention, shuffled reductions, parser reuse)."
