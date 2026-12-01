#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p temp/counter
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
"${RUBY:-ruby}" scripts/audit/counter_bounds.rb > temp/counter/ruby.txt
crystal run scripts/audit/counter_bounds.cr > temp/counter/crystal.txt
diff -u temp/counter/ruby.txt temp/counter/crystal.txt
echo "Counter boundary sequences agree with Ruby"
