#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p temp/declarations
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
"${RUBY:-ruby}" scripts/audit/declaration_nodes.rb > temp/declarations/ruby.txt
crystal run scripts/audit/declaration_nodes.cr > temp/declarations/crystal.txt
diff -u temp/declarations/ruby.txt temp/declarations/crystal.txt
echo "Declaration stream, evaluation and syntax probes agree"
