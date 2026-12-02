#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p temp/character-codes
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
"${RUBY:-ruby}" scripts/audit/character_codes.rb > temp/character-codes/ruby.jsonl
crystal run scripts/audit/character_codes.cr > temp/character-codes/crystal.jsonl
diff -u temp/character-codes/ruby.jsonl temp/character-codes/crystal.jsonl
crystal run -Duse_logos_lexer scripts/audit/character_codes.cr > temp/character-codes/logos.jsonl
diff -u temp/character-codes/ruby.jsonl temp/character-codes/logos.jsonl
echo "Character codes, allocation, phases and failure-state probes agree for both lexer backends"
