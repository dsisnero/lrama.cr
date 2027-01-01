#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/vendor-parameter-errors"
mkdir -p "$scratch"
oracle="${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}"
"${RUBY:-ruby}" -EUTF-8 scripts/audit/vendor_parameter_errors.rb "$oracle" > "$scratch/source.jsonl"
diff -u spec/fixtures/vendor/parameter_errors/oracle.jsonl "$scratch/source.jsonl"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_parameter_errors.cr > "$scratch/$frontend.jsonl"
  diff -u "$scratch/source.jsonl" "$scratch/$frontend.jsonl"
  echo "$frontend: 74 complete CLI workflows and twelve direct resolver observations match frozen source."
done
