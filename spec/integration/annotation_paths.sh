#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/annotation-paths"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/annotation_paths.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/annotation_paths.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/annotation_paths.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
echo "26 complete annotation/cache/propagation and IELR graph observations match Ruby in both frontends"
