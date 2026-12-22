#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/counterexample-contracts"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/counterexample_contracts.rb > "$scratch/source.jsonl"
diff -u spec/fixtures/counterexample_contracts/oracle.jsonl "$scratch/source.jsonl"
"${RUBY:-ruby}" scripts/audit/counterexample_contracts.rb lrama --boundaries > "$scratch/source-boundaries.jsonl"
diff -u spec/fixtures/counterexample_contracts/source-boundaries.jsonl "$scratch/source-boundaries.jsonl"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} scripts/audit/counterexample_contracts.cr -o "$scratch/probe-$frontend"
  "$scratch/probe-$frontend" > "$scratch/$frontend.jsonl"
  diff -u "$scratch/source.jsonl" "$scratch/$frontend.jsonl"
  "$scratch/probe-$frontend" --boundaries > "$scratch/$frontend-boundaries.jsonl"
  diff -u spec/fixtures/counterexample_contracts/native-boundaries.jsonl "$scratch/$frontend-boundaries.jsonl"
done
echo "93 complete counterexample constructor/path/search/derivation/report/state observations match both frontends; ten complete invalid-query boundaries are preserved."
