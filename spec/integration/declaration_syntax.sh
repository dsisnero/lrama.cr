#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/declaration-syntax"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/declaration_syntax.rb > "$scratch/ruby.jsonl"
diff -u spec/fixtures/declaration_syntax/oracle.jsonl "$scratch/ruby.jsonl"
"${RUBY:-ruby}" scripts/audit/declaration_syntax.rb lrama --exceptions > "$scratch/source-exceptions.jsonl"
diff -u spec/fixtures/declaration_syntax/source-exceptions.jsonl "$scratch/source-exceptions.jsonl"
python3 scripts/audit/declaration_syntax_cli.py source "${RUBY:-ruby}" > "$scratch/source-cli.jsonl"
diff -u spec/fixtures/declaration_syntax/cli-oracle.jsonl "$scratch/source-cli.jsonl"
python3 scripts/audit/declaration_syntax_cli.py source "${RUBY:-ruby}" --boundaries > "$scratch/source-cli-boundaries.jsonl"
diff -u spec/fixtures/declaration_syntax/source-cli-boundaries.jsonl "$scratch/source-cli-boundaries.jsonl"
"${RUBY:-ruby}" scripts/audit/declaration_syntax_execution.rb "$scratch/source.c" lrama 0
"${CC:-cc}" -w "$scratch/source.c" -o "$scratch/source"
"$scratch/source" > "$scratch/source.txt"
diff -u spec/fixtures/declaration_syntax/execution.expected "$scratch/source.txt"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} scripts/audit/declaration_syntax.cr -o "$scratch/probe-$frontend"
  "$scratch/probe-$frontend" > "$scratch/$frontend.jsonl"
  "$scratch/probe-$frontend" --exceptions > "$scratch/$frontend-exceptions.jsonl"
  diff -u spec/fixtures/declaration_syntax/native-exceptions.jsonl "$scratch/$frontend-exceptions.jsonl"
  diff -u "$scratch/ruby.jsonl" "$scratch/$frontend.jsonl"
  crystal build ${flags[@]+"${flags[@]}"} src/lrama/main.cr -o "$scratch/cli-$frontend"
  python3 scripts/audit/declaration_syntax_cli.py "$scratch/cli-$frontend" > "$scratch/$frontend-cli.jsonl"
  diff -u "$scratch/source-cli.jsonl" "$scratch/$frontend-cli.jsonl"
  python3 scripts/audit/declaration_syntax_cli.py "$scratch/cli-$frontend" --boundaries > "$scratch/$frontend-cli-boundaries.jsonl"
  diff -u spec/fixtures/declaration_syntax/native-cli-boundaries.jsonl "$scratch/$frontend-cli-boundaries.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/declaration_syntax_execution.cr -- "$scratch/program.cr"
  if [[ "$frontend" == default ]]; then cp "$scratch/program.cr" "$scratch/program-default.cr"; else diff -u "$scratch/program-default.cr" "$scratch/program.cr"; fi
  for backend in default logos; do
    generated_flags=()
    if [[ "$backend" == logos ]]; then generated_flags=(-Duse_logos_generated_lexer); fi
    binary="$scratch/$frontend-$backend"
    crystal build ${generated_flags[@]+"${generated_flags[@]}"} "$scratch/program.cr" -o "$binary"
    "$binary" > "$binary.txt"
    diff -u "$scratch/source.txt" "$binary.txt"
  done
done
echo "108 declaration syntax/state observations and 106 CLI outcomes agree in both frontends; two complete CLI parameter-language boundaries remain explicit; four native and one source C parse execute empty define, prologue order and parameterized lowering."
