#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache/feature-flags}"
scratch="$PWD/temp/feature-flags"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/feature_flags.rb > "$scratch/ruby.jsonl"
diff -u spec/fixtures/feature_flags/oracle.jsonl "$scratch/ruby.jsonl"
python3 scripts/audit/feature_flags_cli.py source "${RUBY:-ruby}" > "$scratch/cli-source.jsonl"
diff -u spec/fixtures/feature_flags/cli-oracle.jsonl "$scratch/cli-source.jsonl"
: > "$scratch/source.txt"
for index in 0 1 2; do
  "${RUBY:-ruby}" scripts/audit/feature_flags_execution.rb "$scratch/source-$index.c" lrama "$index"
  "${CC:-cc}" -w "$scratch/source-$index.c" -o "$scratch/source-$index"
  "$scratch/source-$index" >> "$scratch/source.txt"
done
diff -u spec/fixtures/feature_flags/execution.expected "$scratch/source.txt"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/feature_flags.cr > "$scratch/$frontend.jsonl"
  diff -u "$scratch/ruby.jsonl" "$scratch/$frontend.jsonl"
  crystal build ${flags[@]+"${flags[@]}"} scripts/audit/feature_flags_cli.cr -o "$scratch/cli-$frontend"
  python3 scripts/audit/feature_flags_cli.py "$scratch/cli-$frontend" > "$scratch/cli-$frontend.jsonl"
  diff -u "$scratch/cli-source.jsonl" "$scratch/cli-$frontend.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/feature_flags_execution.cr -- "$scratch/program.cr"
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
echo "27 scoped flag observations and nine CLI results match both frontends; twelve native and three source C parses execute location modes."
