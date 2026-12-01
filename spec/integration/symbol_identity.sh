#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p temp/symbol-id
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
"${RUBY:-ruby}" scripts/audit/symbol_identity.rb > temp/symbol-id/ruby.txt
crystal run scripts/audit/symbol_identity.cr > temp/symbol-id/crystal.txt
diff -u temp/symbol-id/ruby.txt temp/symbol-id/crystal.txt
echo "Symbol identity, nullable Type, locations and parser probes agree"
