#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/action-body-lexing"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/action_body_lexing.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/action_body_lexing.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/action_body_lexing.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
crystal run scripts/audit/action_body_lexing.cr -- --native > "$scratch/native.jsonl"
crystal run src/lrama/main.cr -- spec/fixtures/action_body_lexing/protected.y -o "$scratch/parser.cr"
cp "$scratch/parser.cr" "$scratch/parser-default.cr"
crystal run -Duse_logos_lexer src/lrama/main.cr -- spec/fixtures/action_body_lexing/protected.y -o "$scratch/parser.cr"
diff -u "$scratch/parser-default.cr" "$scratch/parser.cr"
crystal build "$scratch/parser.cr" -o "$scratch/default"
crystal build -Duse_logos_generated_lexer "$scratch/parser.cr" -o "$scratch/logos"
for backend in default logos; do
  "$scratch/$backend" > "$scratch/$backend.txt"
  diff -u spec/fixtures/action_body_lexing/protected.expected "$scratch/$backend.txt"
done
echo "Action/prologue/EOF captures match Ruby in both frontends; native protected/interpolated programs execute"
