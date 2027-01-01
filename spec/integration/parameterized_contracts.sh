#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/parameterized-contracts"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/parameterized_contracts.rb > "$scratch/ruby.jsonl"
diff -u spec/fixtures/parameterized_contracts/oracle.jsonl "$scratch/ruby.jsonl"
"${RUBY:-ruby}" -EUTF-8 scripts/audit/parameterized_contracts.rb "${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}" --parsed > "$scratch/current.jsonl"
diff -u spec/fixtures/vendor/parameter_errors/contracts-current.jsonl "$scratch/current.jsonl"
python3 - "$scratch/ruby.jsonl" "$scratch/current.jsonl" "$scratch/expected.jsonl" <<'PYTHON'
import json,sys
from pathlib import Path
old=[json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
current={row[1]:row for row in (json.loads(line) for line in Path(sys.argv[2]).read_text().splitlines())}
assert len(old)==24 and len(current)==9
for row in old:
    if row[0]!='parsed':continue
    new=current[row[1]]
    assert row[:6]==new[:6]
    assert row[6][0]==new[6][0]
    if new[6][0]=='error':
        row[6]=new[6]
    else:
        assert len(row[6][1])==len(new[6][1])
        for before,after in zip(row[6][1],new[6][1]):
            assert before[:2]==after[:2]
            # Only source locations migrate here. Retain the pinned native action
            # and unit-reduction controls, including complete code/reference data.
            before[2:4]=after[2:4]
Path(sys.argv[3]).write_text(''.join(json.dumps(row,ensure_ascii=False,separators=(',',':'))+'\n' for row in old))
PYTHON
: > "$scratch/source.txt"
for index in 0 1; do
  "${RUBY:-ruby}" scripts/audit/parameterized_execution.rb "$scratch/source-$index.c" lrama "$index"
  "${CC:-cc}" -w "$scratch/source-$index.c" -o "$scratch/source-$index"
  "$scratch/source-$index" >> "$scratch/source.txt"
done
diff -u spec/fixtures/parameterized_contracts/execution.expected "$scratch/source.txt"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/parameterized_contracts.cr > "$scratch/$frontend.jsonl"
  diff -u "$scratch/expected.jsonl" "$scratch/$frontend.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/parameterized_execution.cr -- "$scratch/program.cr"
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
echo "24 complete scoped parameterized observations match both frontends; eight native and two source C parses execute ordinary/Unicode inline rules."
