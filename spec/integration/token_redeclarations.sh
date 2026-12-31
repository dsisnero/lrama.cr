#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/token-redeclarations"
mkdir -p "$scratch"
"${RUBY:-ruby}" -EUTF-8 scripts/audit/token_redeclarations.rb "${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}" > "$scratch/ruby.jsonl"
diff -u spec/fixtures/vendor/warnings/token-redeclarations.jsonl "$scratch/ruby.jsonl"
crystal run scripts/audit/token_redeclarations.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/token_redeclarations.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
echo "17 complete token warning/span/history and dispatcher observations match Ruby in both frontends"
