#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/generator-params"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/generator_params.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/generator_params.cr > "$scratch/crystal.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/crystal.jsonl"
for name in zero single multiple common empty; do
  crystal run src/lrama/main.cr -- "spec/fixtures/generator_params/$name.y" -o "$scratch/parser.cr"
  cp "$scratch/parser.cr" "$scratch/$name.cr"
  for backend in default logos; do
    if [[ "$backend" == logos ]]; then
      crystal build -Duse_logos_generated_lexer "$scratch/$name.cr" -o "$scratch/$name-$backend"
    else
      crystal build "$scratch/$name.cr" -o "$scratch/$name-$backend"
    fi
    "$scratch/$name-$backend" > "$scratch/$name-$backend.txt"
    diff -u "spec/fixtures/generator_params/$name.expected" "$scratch/$name-$backend.txt"
  done
done
echo "All parameter blocks match Ruby; zero/single/plural/common/empty generated APIs execute in both lexer backends"
