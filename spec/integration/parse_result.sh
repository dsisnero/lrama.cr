#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/parse-result"
mkdir -p "$scratch"
export TMPDIR="${TMPDIR:-$scratch}"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal run ${flags[@]+"${flags[@]}"} src/lrama/main.cr -- -e spec/fixtures/parse_result/ast.crg -o "$scratch/result_ast.cr"
  crystal run ${flags[@]+"${flags[@]}"} src/lrama/main.cr -- spec/fixtures/parse_result/nullable.y -o "$scratch/nullable.cr"
  cp spec/fixtures/parse_result/consumer.cr "$scratch/consumer.cr"
  for backend in default logos; do
    generated_flags=()
    if [[ "$backend" == logos ]]; then generated_flags=(-Duse_logos_generated_lexer); fi
    crystal build ${generated_flags[@]+"${generated_flags[@]}"} "$scratch/consumer.cr" -o "$scratch/$frontend-$backend"
    "$scratch/$frontend-$backend"
  done
done
echo "Parse-result consumers execute across both grammar frontends and generated lexer backends."
