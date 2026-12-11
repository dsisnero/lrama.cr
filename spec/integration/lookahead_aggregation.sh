#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/lookahead-aggregation"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/lookahead_aggregation.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/lookahead_aggregation.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/lookahead_aggregation.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
echo "42 complete aggregation/assignment and LALR/IELR graph observations match Ruby in both frontends"
