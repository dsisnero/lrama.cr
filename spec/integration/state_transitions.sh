#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/state-transitions"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/state_transitions.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/state_transitions.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/state_transitions.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
echo "14 complete transition/cache and graph/relation observations match Ruby in both frontends"
