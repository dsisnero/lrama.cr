#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/empty-tokens"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/empty_tokens.rb > "$scratch/ruby.jsonl"
diff -u spec/fixtures/empty_tokens/oracle.jsonl "$scratch/ruby.jsonl"
"${RUBY:-ruby}" scripts/audit/empty_tokens.rb lrama --boundaries > "$scratch/source-boundaries.jsonl"
diff -u spec/fixtures/empty_tokens/source-boundaries.jsonl "$scratch/source-boundaries.jsonl"
: > "$scratch/source.txt"
for index in 0 1 2 3 4 5 6 7; do
  "${RUBY:-ruby}" scripts/audit/empty_execution.rb "$scratch/source-$index.c" lrama "$index"
  "${CC:-cc}" -w "$scratch/source-$index.c" -o "$scratch/source-$index"
  "$scratch/source-$index" >> "$scratch/source.txt"
done
diff -u spec/fixtures/empty_tokens/execution.expected "$scratch/source.txt"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} scripts/audit/empty_tokens.cr -o "$scratch/probe-$frontend"
  python3 - "$scratch/probe-$frontend" "$scratch/$frontend.jsonl" <<'PY'
from pathlib import Path
import subprocess,sys
result = subprocess.run([sys.argv[1]],capture_output=True,text=True,timeout=30,check=True)
assert not result.stderr,result.stderr
Path(sys.argv[2]).write_text(result.stdout)
PY
  diff -u "$scratch/ruby.jsonl" "$scratch/$frontend.jsonl"
  "$scratch/probe-$frontend" --boundaries > "$scratch/$frontend-boundaries.jsonl"
  diff -u spec/fixtures/empty_tokens/native-boundaries.jsonl "$scratch/$frontend-boundaries.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/empty_execution.cr -- "$scratch/program.cr"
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
echo "36 complete Empty token/nullable/FIRST/lowering/state observations match both frontends; two complete error boundaries checked separately; thirty-two native and eight source C parses cover empty/nonempty alternatives."
