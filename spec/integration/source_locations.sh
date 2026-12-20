#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/source-locations"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/source_locations.rb > "$scratch/ruby.jsonl"
crystal run scripts/audit/source_locations.cr > "$scratch/crystal.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/crystal.jsonl"
echo "55 complete source-file/span/formatter observations match Ruby."
