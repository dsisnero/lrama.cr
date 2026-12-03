#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/action-reference-quoting"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/action_reference_quoting.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/action_reference_quoting.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/action_reference_quoting.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
crystal run scripts/audit/action_reference_quoting.cr -- --native > "$scratch/native-extensions.jsonl"
crystal run src/lrama/main.cr -- spec/fixtures/action_reference_quoting/interpolation.y -o "$scratch/parser.cr"
cp "$scratch/parser.cr" "$scratch/parser-default.cr"
crystal run -Duse_logos_lexer src/lrama/main.cr -- spec/fixtures/action_reference_quoting/interpolation.y -o "$scratch/parser.cr"
diff -u "$scratch/parser-default.cr" "$scratch/parser.cr"
crystal build "$scratch/parser.cr" -o "$scratch/default"
crystal build -Duse_logos_generated_lexer "$scratch/parser.cr" -o "$scratch/logos"
for backend in default logos; do
  "$scratch/$backend" > "$scratch/$backend.txt"
  diff -u spec/fixtures/action_reference_quoting/interpolation.expected "$scratch/$backend.txt"
done
echo "Source quote/comment references agree in both frontends; native interpolation/hash-comment cases and generated programs pass"
