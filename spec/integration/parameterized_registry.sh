#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/parameterized-registry"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/parameterized_registry.rb > "$scratch/ruby.jsonl"
diff -u spec/fixtures/parameterized_registry/oracle.jsonl "$scratch/ruby.jsonl"
"${RUBY:-ruby}" -EUTF-8 scripts/audit/parameterized_registry.rb "${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}" --outcomes > "$scratch/current.jsonl"
diff -u spec/fixtures/vendor/parameter_errors/registry-current.jsonl "$scratch/current.jsonl"
python3 - "$scratch/ruby.jsonl" "$scratch/current.jsonl" "$scratch/expected.jsonl" <<'PYTHON'
import json,sys
from pathlib import Path
old=[json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
current=dict(json.loads(line) for line in Path(sys.argv[2]).read_text().splitlines())
def migrate(before,after):
    assert before[0]==after[0]
    if after[0]=='error':
        assert 'Parameterized rule does not exist.' in after[1] or 'Invalid number of arguments.' in after[1]
        return after
    assert len(before[1])==len(after[1])
    for a,b in zip(before[1],after[1]):
        assert a[:2]==b[:2]
        a[2:4]=b[2:4]
    return before
for row in old:
    if row[0]=='prepared':
        if row[1]=='injected-cycle':
            assert row[12][0]==current[row[1]][0]=='error'
        else:row[12]=migrate(row[12],current[row[1]])
    if row[0]=='after-prepare':
        row[2]=migrate(['ok',row[2]],current['after-prepare/before'])[1]
        row[3]=migrate(['ok',row[3]],current['after-prepare/after'])[1]
Path(sys.argv[3]).write_text(''.join(json.dumps(row,ensure_ascii=False,separators=(',',':'))+'\n' for row in old))
PYTHON
: > "$scratch/source.txt"
for index in 0 1 2; do
  "${RUBY:-ruby}" scripts/audit/registry_execution.rb "$scratch/source-$index.c" lrama "$index"
  "${CC:-cc}" -w "$scratch/source-$index.c" -o "$scratch/source-$index"
  "$scratch/source-$index" >> "$scratch/source.txt"
done
diff -u spec/fixtures/parameterized_registry/execution.expected "$scratch/source.txt"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} scripts/audit/parameterized_registry.cr -o "$scratch/probe-$frontend"
  python3 - "$scratch/probe-$frontend" "$scratch/$frontend.jsonl" <<'PY'
from pathlib import Path
import subprocess,sys
result = subprocess.run([sys.argv[1]],capture_output=True,text=True,timeout=30,check=True)
assert not result.stderr,result.stderr
Path(sys.argv[2]).write_text(result.stdout)
PY
  diff -u "$scratch/expected.jsonl" "$scratch/$frontend.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/registry_execution.cr -- "$scratch/program.cr"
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
echo "21 scoped registry/lifecycle observations match both frontends; twelve native and three source C parses exercise replacement, injection and prepending."
