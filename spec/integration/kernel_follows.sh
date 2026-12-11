#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/kernel-follows"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/kernel_follows.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/kernel_follows.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/kernel_follows.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
echo "20 complete kernel base/internal/membership/successor observations match Ruby in both frontends"
