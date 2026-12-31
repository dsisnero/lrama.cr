#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/conflict-counts"
mkdir -p "$scratch"
"${RUBY:-ruby}" -EUTF-8 scripts/audit/conflict_counts.rb "${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}" > "$scratch/ruby.jsonl"
diff -u spec/fixtures/vendor/warnings/conflict-counts.jsonl "$scratch/ruby.jsonl"
crystal run scripts/audit/conflict_counts.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/conflict_counts.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
echo "42 complete LALR/IELR conflict, selection, report, warning and expectation observations match Ruby in both frontends"
