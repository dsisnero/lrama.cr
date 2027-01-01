#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/type-registry"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/type_registry.rb "${VENDOR_INTAKE_SOURCE:?}" > "$scratch/ruby.jsonl"
diff -u spec/fixtures/type_registry/oracle.jsonl "$scratch/ruby.jsonl"
"${RUBY:-ruby}" -EUTF-8 scripts/audit/vendor_parameter_sites.rb "${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}" > "$scratch/sites.jsonl"
diff -u spec/fixtures/vendor/parameter_errors/consumer-sites.jsonl "$scratch/sites.jsonl"
# Current source observations stay intact; only the accepted native raw builder
# tag metadata differs for these two existing parameterized controls.
python3 - "$scratch/ruby.jsonl" "$scratch/expected.jsonl" <<'PYTHON'
import json,sys,copy
from pathlib import Path
rows=[json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
bounds=[json.loads(line) for line in Path('spec/fixtures/type_registry/native-tag-boundaries.jsonl').read_text().splitlines()]
assert len(bounds)==2
for bound in bounds:
    index=next(i for i,row in enumerate(rows) if row[:3]==bound[:3])
    expected=copy.deepcopy(rows[index])
    assert expected[9][1][8]==['Tag','<first>',[2,6,2,13]]
    expected[9][1][8]=['Tag','<generated>',[3,14,3,25]]
    assert bound==expected
    rows[index]=bound
Path(sys.argv[2]).write_text(''.join(json.dumps(row,separators=(',',':'))+'\n' for row in rows))
PYTHON
"${RUBY:-ruby}" scripts/audit/type_registry.rb "$VENDOR_INTAKE_SOURCE" --boundaries > "$scratch/source-boundaries.jsonl"
diff -u spec/fixtures/type_registry/source-boundaries.jsonl "$scratch/source-boundaries.jsonl"
: > "$scratch/source.txt"
for index in 0 1 2 3; do
  "${RUBY:-ruby}" scripts/audit/type_execution.rb "$scratch/source-$index.c" "$VENDOR_INTAKE_SOURCE" "$index"
  "${CC:-cc}" -w "$scratch/source-$index.c" -o "$scratch/source-$index"
  "$scratch/source-$index" >> "$scratch/source.txt"
done
diff -u spec/fixtures/type_registry/execution.expected "$scratch/source.txt"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} scripts/audit/type_registry.cr -o "$scratch/probe-$frontend"
  python3 - "$scratch/probe-$frontend" "$scratch/$frontend.jsonl" <<'PY'
from pathlib import Path
import subprocess,sys
result = subprocess.run([sys.argv[1]],capture_output=True,text=True,timeout=30,check=True)
assert not result.stderr,result.stderr
Path(sys.argv[2]).write_text(result.stdout)
PY
  diff -u "$scratch/expected.jsonl" "$scratch/$frontend.jsonl"
  "$scratch/probe-$frontend" --boundaries > "$scratch/$frontend-boundaries.jsonl"
  diff -u spec/fixtures/type_registry/source-boundaries.jsonl "$scratch/$frontend-boundaries.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/type_execution.cr -- "$scratch/program.cr"
  if [[ "$frontend" == default ]]; then cp "$scratch/program.cr" "$scratch/program-default.cr"; else diff -u "$scratch/program-default.cr" "$scratch/program.cr"; fi
  for backend in default logos; do
    generated_flags=()
    if [[ "$backend" == logos ]]; then generated_flags=(-Duse_logos_generated_lexer); fi
    binary="$scratch/$frontend-$backend"
    crystal build ${generated_flags[@]+"${generated_flags[@]}"} "$scratch/program.cr" -o "$binary"
    python3 - "$binary" "$binary.txt" <<'PY'
from pathlib import Path
import subprocess,sys
result = subprocess.run([sys.argv[1]],capture_output=True,text=True,timeout=30,check=True)
assert not result.stderr,result.stderr
Path(sys.argv[2]).write_text(result.stdout)
PY
    diff -u "$scratch/source.txt" "$binary.txt"
  done
done
echo "37 complete shared type registry/lowering/state observations and two explicit native raw-tag boundaries pass both frontends; two formerly divergent reference-location snapshots now match the source; sixteen native and four source C parses exercise reordered, rebuilt, parameterized and inline tags."
