#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/vendor-warnings"
mkdir -p "$scratch"
oracle="${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}"
"${RUBY:-ruby}" -EUTF-8 scripts/audit/vendor_warnings.rb "$oracle" > "$scratch/source.jsonl"
diff -u spec/fixtures/vendor/warnings/oracle.jsonl "$scratch/source.jsonl"
"${RUBY:-ruby}" -EUTF-8 scripts/audit/vendor_warnings_cli.rb "$oracle" > "$scratch/cli-source.jsonl"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_warnings.cr > "$scratch/$frontend.jsonl"
  diff -u "$scratch/source.jsonl" "$scratch/$frontend.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_warnings_cli.cr > "$scratch/cli-$frontend.jsonl"
  diff -u "$scratch/cli-source.jsonl" "$scratch/cli-$frontend.jsonl"
  echo "$frontend: complete warning observations and 98 real CLI workflows match frozen source."
done
