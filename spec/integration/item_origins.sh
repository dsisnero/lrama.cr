#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/item-origins"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/item_origins.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/item_origins.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/item_origins.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
echo "28 complete origin/dependency/cache and IELR graph observations match Ruby in both frontends"
