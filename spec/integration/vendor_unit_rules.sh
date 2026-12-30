#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/vendor-unit"
mkdir -p "$scratch"
oracle="${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}"
"${RUBY:-ruby}" scripts/audit/vendor_unit_tables.rb "$oracle" > "$scratch/source.jsonl"
python3 scripts/audit/vendor_tables_cases.py "$scratch/all-cases.json"
python3 - "$scratch/all-cases.json" "$scratch/execution.json" <<'PY'
import json,sys
from pathlib import Path
rows=[]
for entry in json.loads(Path(sys.argv[1]).read_text()):
    if '/keep=False/shuffled=False' not in entry['name']: continue
    for flag in ['false','true']:
        row=dict(entry)
        row['name'] += '/unit='+flag
        for key in ['source','native']:
            row[key]=row[key].replace('%%',f'%define lr.eliminate-unit-rules {flag}\n%%',1)
        rows.append(row)
assert len(rows)==40
Path(sys.argv[2]).write_text(json.dumps(rows))
PY
run_parser() {
  python3 - "$1" <<'PY'
import subprocess,sys
result=subprocess.run([sys.argv[1]],capture_output=True,text=True,timeout=30)
assert result.returncode==0 and not result.stderr,(result.returncode,result.stdout,result.stderr)
sys.stdout.write(result.stdout)
PY
}
: > "$scratch/source-all.txt"
for index in {0..39}; do
  "${RUBY:-ruby}" scripts/audit/vendor_analysis_execution.rb "$scratch/source-$index.c" "$oracle" "$index" "$scratch/execution.json"
  "${CC:-cc}" -w "$scratch/source-$index.c" -o "$scratch/source-$index"
  run_parser "$scratch/source-$index" >> "$scratch/source-all.txt"
done
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_unit_tables.cr > "$scratch/$frontend.jsonl"
  diff -u "$scratch/source.jsonl" "$scratch/$frontend.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_unit_render.cr
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_analysis_execution.cr -- "$scratch/program-$frontend.cr" "$scratch/execution.json"
  for backend in default logos; do
    flags=()
    if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
    crystal build ${flags[@]+"${flags[@]}"} "$scratch/program-$frontend.cr" -o "$scratch/$frontend-$backend"
    run_parser "$scratch/$frontend-$backend" > "$scratch/$frontend-$backend.txt"
    diff -u "$scratch/source-all.txt" "$scratch/$frontend-$backend.txt"
  done
  echo "$frontend: 352 complete source/metadata/export configurations, 164 identical native renders and 40 parser cases pass."
done
echo "40 source C parsers and 160 preserved native configurations pass with unit flags disabled/enabled and parser reuse."
