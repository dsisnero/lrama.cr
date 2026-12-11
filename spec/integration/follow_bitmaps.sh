#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/follow-bitmaps"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/follow_bitmaps.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/follow_bitmaps.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/follow_bitmaps.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
echo "34 complete follow bitmap/dependency and IELR graph observations match Ruby in both frontends"
