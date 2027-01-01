#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/rule-code-projections"
mkdir -p "$scratch"
source_flags=(-I "$PWD/temp/linked-diagrams/reference-gems/railroad_diagrams/lib" -I "$PWD/temp/linked-diagrams/reference-gems/rexml/lib")
"${RUBY:-ruby}" "${source_flags[@]}" scripts/audit/rule_code_projections.rb > "$scratch/ruby.jsonl"
diff -u spec/fixtures/rule_code_projections/oracle.jsonl "$scratch/ruby.jsonl"
"${RUBY:-ruby}" -EUTF-8 scripts/audit/vendor_parameter_sites.rb "${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}" > "$scratch/sites.jsonl"
diff -u spec/fixtures/vendor/parameter_errors/consumer-sites.jsonl "$scratch/sites.jsonl"
python3 - "$scratch/ruby.jsonl" "$scratch/sites.jsonl" "$scratch/expected.jsonl" <<'PYTHON'
import json,sys
from pathlib import Path
old=[json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
sites=next(row[2] for row in (json.loads(line) for line in Path(sys.argv[2]).read_text().splitlines()) if row[:2]==['projections','parameterized'])
for row in old:
    if row[:2]!=['rules','parameterized']:continue
    assert len(row[3])==len(sites)
    for query,site in zip(row[3],sites):
        rule=query[0]
        assert [rule[0],rule[1],rule[3]]==site[:3]
        rule[2],rule[4]=site[3:]
Path(sys.argv[3]).write_text(''.join(json.dumps(row,ensure_ascii=False,separators=(',',':'))+'\n' for row in old))
PYTHON
for boundary in exceptions backend; do
  "${RUBY:-ruby}" "${source_flags[@]}" scripts/audit/rule_code_projections.rb lrama "--$boundary" > "$scratch/source-$boundary.jsonl"
  diff -u "spec/fixtures/rule_code_projections/source-$boundary.jsonl" "$scratch/source-$boundary.jsonl"
done
: > "$scratch/source.txt"
for index in 0 1 2 3; do
  "${RUBY:-ruby}" scripts/audit/rule_projection_execution.rb "$scratch/source-$index.c" lrama "$index"
  "${CC:-cc}" -w "$scratch/source-$index.c" -o "$scratch/source-$index"
  "$scratch/source-$index" >> "$scratch/source.txt"
done
diff -u spec/fixtures/rule_code_projections/execution.expected "$scratch/source.txt"
: > "$scratch/source-c.txt"
for index in 0 1 2 3 4 5 6; do
  "${RUBY:-ruby}" scripts/audit/rule_projection_c.rb "$scratch/source-action-$index.c" lrama "$index"
  "${CC:-cc}" -w "$scratch/source-action-$index.c" -o "$scratch/source-action-$index"
  "$scratch/source-action-$index" >> "$scratch/source-c.txt"
done
diff -u spec/fixtures/rule_code_projections/c_execution.expected "$scratch/source-c.txt"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} scripts/audit/rule_code_projections.cr -o "$scratch/probe-$frontend"
  "$scratch/probe-$frontend" > "$scratch/$frontend.jsonl"
  diff -u "$scratch/expected.jsonl" "$scratch/$frontend.jsonl"
  for boundary in exceptions backend; do
    "$scratch/probe-$frontend" "--$boundary" > "$scratch/$frontend-$boundary.jsonl"
    diff -u "spec/fixtures/rule_code_projections/native-$boundary.jsonl" "$scratch/$frontend-$boundary.jsonl"
  done
  crystal build ${flags[@]+"${flags[@]}"} scripts/audit/rule_projection_c.cr -o "$scratch/c-generator-$frontend"
  : > "$scratch/$frontend-c.txt"
  for index in 0 1 2 3 4 5 6; do
    "$scratch/c-generator-$frontend" "$scratch/$frontend-action-$index.c" "$index"
    diff -u "$scratch/source-action-$index.c" "$scratch/$frontend-action-$index.c"
    "${CC:-cc}" -w "$scratch/$frontend-action-$index.c" -o "$scratch/$frontend-action-$index"
    "$scratch/$frontend-action-$index" >> "$scratch/$frontend-c.txt"
  done
  diff -u "$scratch/source-c.txt" "$scratch/$frontend-c.txt"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/rule_projection_execution.cr -- "$scratch/program.cr"
  if [[ "$frontend" == default ]]; then cp "$scratch/program.cr" "$scratch/program-default.cr"; else diff -u "$scratch/program-default.cr" "$scratch/program.cr"; fi
  for backend in default logos; do
    generated_flags=()
    if [[ "$backend" == logos ]]; then generated_flags=(-Duse_logos_generated_lexer); fi
    binary="$scratch/$frontend-$backend"
    crystal build ${generated_flags[@]+"${generated_flags[@]}"} "$scratch/program.cr" -o "$binary"
    python3 - "$binary" "$binary.txt" <<'PY'
from pathlib import Path
import subprocess, sys
result = subprocess.run([sys.argv[1]],capture_output=True,text=True,timeout=30,check=True)
assert not result.stderr,result.stderr
Path(sys.argv[2]).write_text(result.stdout)
PY
    diff -u "$scratch/source.txt" "$binary.txt"
  done
done
echo "104 rule/code/diagram/state observations match both frontends; 31 exception and eleven renderer records retain complete backend boundaries; seven source and fourteen native C action projections plus four source C and sixteen Crystal parses execute default/zero/empty/index semantics."
