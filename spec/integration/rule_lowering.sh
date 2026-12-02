#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p temp/lowering
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
"${RUBY:-ruby}" scripts/audit/rule_lowering.rb > temp/lowering/ruby.txt
crystal run scripts/audit/rule_lowering.cr > temp/lowering/crystal.txt
diff -u temp/lowering/ruby.txt temp/lowering/crystal.txt
echo "Raw rule identities, locations, aliases and diagnostics agree"
