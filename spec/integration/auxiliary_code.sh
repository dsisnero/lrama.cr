#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/auxiliary-code"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/auxiliary_code.rb > "$scratch/ruby.jsonl"
diff -u spec/fixtures/auxiliary_code/oracle.jsonl "$scratch/ruby.jsonl"
"${RUBY:-ruby}" scripts/audit/auxiliary_code_execution.rb "$scratch/source.c"
"${CC:-cc}" -w "$scratch/source.c" -o "$scratch/source"
"$scratch/source" > "$scratch/source.txt"
diff -u spec/fixtures/auxiliary_code/execution.expected "$scratch/source.txt"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/auxiliary_code.cr > "$scratch/$frontend.jsonl"
  diff -u "$scratch/ruby.jsonl" "$scratch/$frontend.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/auxiliary_code_execution.cr -- "$scratch/program.cr"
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
echo "21 scoped auxiliary observations match both frontends; four native programs and one source C program execute updated prologue/epilogue code."
