#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/logos-integration"
mkdir -p "$scratch"
crystal run src/lrama/main.cr -- spec/fixtures/logos_lexer.y -o "$scratch/parser.cr"
crystal build "$scratch/parser.cr" -o "$scratch/default"
crystal build -Duse_logos_generated_lexer "$scratch/parser.cr" -o "$scratch/logos"
cat > "$scratch/expected" <<'EXPECTED'
WORD:"if"
WORD:"ifelse"
SELECT:nil
NUMBER:42
EQEQ:nil
EQ:nil
EOF
EXPECTED
for backend in default logos; do
  printf 'if ifelse select 42 == = ## # \n' | "$scratch/$backend" > "$scratch/$backend.tokens"
  diff -u "$scratch/expected" "$scratch/$backend.tokens"
  printf '@' | "$scratch/$backend" > "$scratch/$backend.error"
  printf 'error:Unexpected character: 64\n' > "$scratch/expected.error"
  diff -u "$scratch/expected.error" "$scratch/$backend.error"
  printf ' \t\n' | "$scratch/$backend" > "$scratch/$backend.empty"
  printf 'EOF\n' > "$scratch/expected.empty"
  diff -u "$scratch/expected.empty" "$scratch/$backend.empty"
done
# A stateful grammar must fail explicitly rather than silently lex in INITIAL.
awk '{ print } /^%lexer \{/ { print "  state OTHER" }' \
  spec/fixtures/logos_lexer.y > "$scratch/stateful.y"
crystal run src/lrama/main.cr -- "$scratch/stateful.y" -o "$scratch/parser.cr"
if crystal build --no-codegen -Duse_logos_generated_lexer "$scratch/parser.cr" \
    > "$scratch/stateful.log" 2>&1; then
  printf 'Expected a compile error for unsupported Logos lexer states.\n' >&2
  exit 1
fi
rg -q 'Logos generated lexer supports only INITIAL state' "$scratch/stateful.log"
printf 'Generated lexer contracts pass for default and Logos backends.\n'
