#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p temp/actions
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
"${RUBY:-ruby}" scripts/audit/action_contracts.rb > temp/actions/ruby.txt
crystal run scripts/audit/action_contracts.cr > temp/actions/crystal.txt
diff -u temp/actions/ruby.txt temp/actions/crystal.txt
"${RUBY:-ruby}" scripts/audit/declaration_contracts.rb > temp/actions/declaration-ruby.txt
crystal run scripts/audit/declaration_contracts.cr > temp/actions/declaration-crystal.txt
diff -u temp/actions/declaration-ruby.txt temp/actions/declaration-crystal.txt
echo "Action and complete declaration contract probes agree"
