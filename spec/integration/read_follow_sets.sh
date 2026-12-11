#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/read-follow-sets"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/read_follow_sets.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/read_follow_sets.cr > "$scratch/default.jsonl"
python3 scripts/audit/compare_read_follow_sets.py "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/read_follow_sets.cr > "$scratch/logos.jsonl"
python3 scripts/audit/compare_read_follow_sets.py "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
