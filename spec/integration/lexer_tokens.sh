#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/lexer-tokens"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/lexer_tokens.rb > "$scratch/ruby.jsonl"
diff -u spec/fixtures/lexer_tokens/oracle.jsonl "$scratch/ruby.jsonl"
"${RUBY:-ruby}" scripts/audit/lexer_tokens.rb lrama --receipt
crystal run scripts/audit/lexer_tokens.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run scripts/audit/lexer_tokens.cr -- --receipt
crystal run -Duse_logos_lexer scripts/audit/lexer_tokens.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
crystal run -Duse_logos_lexer scripts/audit/lexer_tokens.cr -- --receipt
echo "Token public contracts and evaluator consumers match Ruby in both frontends."
