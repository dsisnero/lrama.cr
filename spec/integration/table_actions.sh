#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/table-actions"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/table_actions.rb > "$scratch/ruby.jsonl"
python3 - "$scratch/ruby.jsonl" "$scratch/runtime.expected" <<'PY'
import json, sys
from pathlib import Path
with open(sys.argv[2], 'w') as out:
    for line in Path(sys.argv[1]).read_text().splitlines():
        name, mode, shuffled, *rest = json.loads(line)
        for text, accepted in rest[-1]:
            out.write(json.dumps([name, mode, shuffled, text, accepted], separators=(',', ':')) + '\n')
PY
run_probe() {
  if [[ "$frontend" == logos ]]; then
    crystal run -Duse_logos_lexer scripts/audit/table_actions.cr -- "$@"
  else
    crystal run scripts/audit/table_actions.cr -- "$@"
  fi
}
for frontend in default logos; do
  run_probe > "$scratch/$frontend.jsonl"
  diff -u "$scratch/ruby.jsonl" "$scratch/$frontend.jsonl"
  run_probe --render "$scratch/$frontend.cr"
  crystal build "$scratch/$frontend.cr" -o "$scratch/$frontend-runtime"
  "$scratch/$frontend-runtime" > "$scratch/$frontend-runtime.jsonl"
  diff -u "$scratch/runtime.expected" "$scratch/$frontend-runtime.jsonl"
done
echo "32 complete action/goto matrices and raw table snapshots match Ruby; generated parsers execute in both frontends"
