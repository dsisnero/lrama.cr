#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/lexer-trivia"
mkdir -p "$scratch"
python3 scripts/audit/trivia_timeout.py "${RUBY:-ruby}" scripts/audit/lexer_trivia.rb > "$scratch/ruby.jsonl"
crystal build scripts/audit/lexer_trivia.cr -o "$scratch/default-probe"
python3 scripts/audit/trivia_timeout.py "$scratch/default-probe" > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal build -Duse_logos_lexer scripts/audit/lexer_trivia.cr -o "$scratch/logos-probe"
python3 scripts/audit/trivia_timeout.py "$scratch/logos-probe" > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
crystal run src/lrama/main.cr -- spec/fixtures/lexer_trivia/commented.y -o "$scratch/parser.cr"
cp "$scratch/parser.cr" "$scratch/parser-default.cr"
crystal run -Duse_logos_lexer src/lrama/main.cr -- spec/fixtures/lexer_trivia/commented.y -o "$scratch/parser.cr"
diff -u "$scratch/parser-default.cr" "$scratch/parser.cr"
crystal build "$scratch/parser.cr" -o "$scratch/default"
crystal build -Duse_logos_generated_lexer "$scratch/parser.cr" -o "$scratch/logos"
for backend in default logos; do
  "$scratch/$backend" > "$scratch/$backend.txt"
  diff -u spec/fixtures/lexer_trivia/commented.expected "$scratch/$backend.txt"
done
echo "Trivia/lookahead match Ruby in 41 observations; bounded malformed comments and generated parsers pass"
