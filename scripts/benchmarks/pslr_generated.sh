#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/pslr-generated-benchmark"
rm -rf "$scratch"
mkdir -p "$scratch"

crystal run --release scripts/benchmarks/pslr_generated.cr -- "$scratch" > "$scratch/generation.jsonl"
crystal build --release "$scratch/pslr_runtime_driver.cr" -o "$scratch/pslr_runtime_driver"
"$scratch/pslr_runtime_driver" > "$scratch/runtime.jsonl"
cat "$scratch/generation.jsonl"
cat "$scratch/runtime.jsonl"
