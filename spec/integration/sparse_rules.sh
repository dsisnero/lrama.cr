#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/sparse-rules"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/sparse_rules.rb > "$scratch/source.jsonl"
diff -u spec/fixtures/sparse_rules/oracle.jsonl "$scratch/source.jsonl"
"${RUBY:-ruby}" scripts/audit/sparse_rules.rb lrama --boundaries > "$scratch/source-boundaries.jsonl"
diff -u spec/fixtures/sparse_rules/source-boundaries.jsonl "$scratch/source-boundaries.jsonl"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} scripts/audit/sparse_rules.cr -o "$scratch/probe-$frontend"
  "$scratch/probe-$frontend" > "$scratch/$frontend.jsonl"
  diff -u "$scratch/source.jsonl" "$scratch/$frontend.jsonl"
  "$scratch/probe-$frontend" --boundaries > "$scratch/$frontend-boundaries.jsonl"
  diff -u spec/fixtures/sparse_rules/native-boundaries.jsonl "$scratch/$frontend-boundaries.jsonl"
done
echo "51 sparse constructor/identity/action/lowering/state observations match both frontends; 16 complete source/native exception boundaries are preserved."
