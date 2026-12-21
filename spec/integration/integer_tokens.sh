#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/integer-tokens"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/integer_tokens.rb > "$scratch/ruby.jsonl"
diff -u spec/fixtures/integer_tokens/oracle.jsonl "$scratch/ruby.jsonl"
"${RUBY:-ruby}" scripts/audit/integer_tokens.rb lrama --boundaries > "$scratch/source-boundaries.jsonl"
diff -u spec/fixtures/integer_tokens/source-boundaries.jsonl "$scratch/source-boundaries.jsonl"
: > "$scratch/source.txt"
for index in 0 1 2 3; do
  "${RUBY:-ruby}" scripts/audit/integer_execution.rb "$scratch/source-$index.c" lrama "$index"
  "${CC:-cc}" -w "$scratch/source-$index.c" -o "$scratch/source-$index"
  "$scratch/source-$index" >> "$scratch/source.txt"
done
diff -u spec/fixtures/integer_tokens/execution.expected "$scratch/source.txt"
python3 scripts/audit/integer_cli.py source "${RUBY:-ruby}" > "$scratch/source-cli.jsonl"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} scripts/audit/integer_tokens.cr -o "$scratch/probe-$frontend"
  python3 - "$scratch/probe-$frontend" "$scratch/$frontend.jsonl" <<'PY'
from pathlib import Path
import subprocess,sys
result = subprocess.run([sys.argv[1]],capture_output=True,text=True,timeout=30,check=True)
assert not result.stderr,result.stderr
Path(sys.argv[2]).write_text(result.stdout)
PY
  diff -u "$scratch/ruby.jsonl" "$scratch/$frontend.jsonl"
  crystal build ${flags[@]+"${flags[@]}"} src/lrama/main.cr -o "$scratch/cli-$frontend"
  python3 scripts/audit/integer_cli.py "$scratch/cli-$frontend" > "$scratch/$frontend-cli.jsonl"
  diff -u "$scratch/source-cli.jsonl" "$scratch/$frontend-cli.jsonl"
  "$scratch/probe-$frontend" --boundaries > "$scratch/$frontend-boundaries.jsonl"
  diff -u spec/fixtures/integer_tokens/native-boundaries.jsonl "$scratch/$frontend-boundaries.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/integer_execution.cr -- "$scratch/program.cr"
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
echo "59 complete integer storage/lexing/directive/state observations match both frontends; four full exception/range boundaries checked separately; sixteen native and four source C parses cover numeric token codes, aliases and conflict expectations."
