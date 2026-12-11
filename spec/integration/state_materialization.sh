#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/state-materialization"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/state_materialization.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/state_materialization.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/state_materialization.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
echo "14 complete materialization/projection/reconstruction observations match Ruby in both frontends"
