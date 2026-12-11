#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/state-items"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/state_items.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/state_items.cr > "$scratch/default.jsonl"
python3 scripts/audit/compare_state_items.py "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/state_items.cr > "$scratch/logos.jsonl"
python3 scripts/audit/compare_state_items.py "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
