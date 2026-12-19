#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/linked-diagrams"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/linked_diagrams.rb > "$scratch/ruby.jsonl"
for backend in default logos; do
  flags=(--no-debug)
  if [[ "$backend" == logos ]]; then flags+=(-Duse_logos_lexer); fi
  crystal run "${flags[@]}" scripts/audit/linked_diagrams.cr > "$scratch/$backend.jsonl"
  diff -u "$scratch/ruby.jsonl" "$scratch/$backend.jsonl"
  crystal build "${flags[@]}" src/lrama/main.cr -o "$scratch/lrama-$backend"
  python3 scripts/audit/diagram_cli.py "$scratch/lrama-$backend" "$scratch/cli-$backend"
done
echo "Linked diagram sections, labels, references, grammar preservation and CLI execution pass in both frontends."
