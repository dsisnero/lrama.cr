#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/vendor-binding"
mkdir -p "$scratch"
oracle="${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to frozen source}"
"${RUBY:-ruby}" scripts/audit/vendor_binding.rb "$oracle" > "$scratch/source.jsonl"
diff -u spec/fixtures/vendor/binding/oracle.jsonl "$scratch/source.jsonl"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_binding.cr > "$scratch/$frontend.jsonl"
  diff -u "$scratch/source.jsonl" "$scratch/$frontend.jsonl"
  echo "$frontend: 183 complete Binding reconstruction, metadata, identity, formatting and resolver observations match frozen source."
done
