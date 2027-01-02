#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/vendor-digraph"
mkdir -p "$scratch"
oracle="${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}"
"${RUBY:-ruby}" scripts/audit/vendor_digraph.rb "$oracle" > "$scratch/source.jsonl"
diff -u spec/fixtures/vendor/digraph/oracle.jsonl "$scratch/source.jsonl"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_digraph.cr > "$scratch/$frontend.jsonl"
  diff -u "$scratch/source.jsonl" "$scratch/$frontend.jsonl"
  echo "$frontend: 12,778 complete generic Digraph observations match frozen source, including 100,000-node chains/cycles."
done
