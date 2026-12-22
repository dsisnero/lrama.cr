#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/semantic-values"
mkdir -p "$scratch"
for algorithm in lalr ielr; do
  mode_flags=()
  if [[ "$algorithm" == ielr ]]; then mode_flags=(--ielr); fi
  : > "$scratch/source-$algorithm.txt"
  for index in 0 1 2 3 4 5 6 7; do
    "${RUBY:-ruby}" scripts/audit/semantic_values.rb "$scratch/source-$algorithm-$index.c" lrama "$index" ${mode_flags[@]+"${mode_flags[@]}"}
    "${CC:-cc}" -w "$scratch/source-$algorithm-$index.c" -o "$scratch/source-$algorithm-$index"
    "$scratch/source-$algorithm-$index" >> "$scratch/source-$algorithm.txt"
  done
  diff -u spec/fixtures/semantic_values/execution.expected "$scratch/source-$algorithm.txt"
  for frontend in default logos; do
    flags=()
    if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
    crystal run ${flags[@]+"${flags[@]}"} scripts/audit/semantic_values.cr -- "$scratch/program.cr" ${mode_flags[@]+"${mode_flags[@]}"}
    if [[ "$frontend" == default ]]; then cp "$scratch/program.cr" "$scratch/program-$algorithm-default.cr"; else diff -u "$scratch/program-$algorithm-default.cr" "$scratch/program.cr"; fi
    for backend in default logos; do
      generated_flags=()
      if [[ "$backend" == logos ]]; then generated_flags=(-Duse_logos_generated_lexer); fi
      binary="$scratch/$algorithm-$frontend-$backend"
      crystal build ${generated_flags[@]+"${generated_flags[@]}"} "$scratch/program.cr" -o "$binary"
      python3 - "$binary" "$binary.txt" <<'PY'
from pathlib import Path
import subprocess,sys
result=subprocess.run([sys.argv[1]],capture_output=True,text=True,check=True,timeout=30)
assert not result.stderr,result.stderr
Path(sys.argv[2]).write_text(result.stdout)
PY
      diff -u "$scratch/source-$algorithm.txt" "$binary.txt"
    done
  done
done
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} src/lrama/main.cr -o "$scratch/cli-$frontend"
  "$scratch/cli-$frontend" -o "$scratch/ast.cr" spec/fixtures/semantic_values/ast.y
  for backend in default logos; do
    flags=()
    if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
    crystal build ${flags[@]+"${flags[@]}"} "$scratch/ast.cr" -o "$scratch/cli-$frontend-$backend"
    "$scratch/cli-$frontend-$backend" > "$scratch/cli-$frontend-$backend.txt"
    diff -u spec/fixtures/semantic_values/ast.expected "$scratch/cli-$frontend-$backend.txt"
  done
done
echo "Eight semantic scenarios / nine parses match sixteen source C programs across LALR/IELR; 72 typed Crystal parses plus four real CLI AST parses pass across both lexer modes."
