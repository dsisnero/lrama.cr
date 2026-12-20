#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/grammar-projections"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/grammar_projections.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/grammar_projections.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/grammar_projections.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
echo "20 complete grammar-root/wrapper/setter observations match Ruby in both frontends."
