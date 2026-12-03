#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/rule-values"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/rule_values.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/rule_values.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/rule_values.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
echo "41 Rule equality/display/trace/diagnostic observations match Ruby in both frontends"
