#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/crg-vs-y-benchmark"
rm -rf "$scratch"
mkdir -p "$scratch"

crystal run --release scripts/benchmarks/crg_vs_y.cr -- "$scratch" > "$scratch/generation.jsonl"
crystal build --release "$scratch/runtime_driver.cr" -o "$scratch/runtime_default"
"$scratch/runtime_default" > "$scratch/runtime_default.jsonl"
crystal build --release -Duse_logos_generated_lexer "$scratch/runtime_driver.cr" -o "$scratch/runtime_logos"
"$scratch/runtime_logos" > "$scratch/runtime_logos.jsonl"
crystal build --release "$scratch/stateful_driver.cr" -o "$scratch/stateful_default"
"$scratch/stateful_default" > "$scratch/runtime_stateful.jsonl"
cat "$scratch/generation.jsonl"
cat "$scratch/runtime_default.jsonl" "$scratch/runtime_logos.jsonl" "$scratch/runtime_stateful.jsonl"
