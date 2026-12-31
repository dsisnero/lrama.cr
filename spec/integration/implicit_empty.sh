#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/implicit-empty"
mkdir -p "$scratch"
"${RUBY:-ruby}" -EUTF-8 scripts/audit/implicit_empty.rb "${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}" > "$scratch/ruby.jsonl"
diff -u spec/fixtures/vendor/warnings/implicit-empty.jsonl "$scratch/ruby.jsonl"
crystal run scripts/audit/implicit_empty.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/implicit_empty.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
for frontend in default logos; do
  flags=(--error-trace)
  if [[ "$frontend" == logos ]]; then flags+=("-Duse_logos_lexer"); fi
  crystal run "${flags[@]}" src/lrama/main.cr -- -W spec/fixtures/implicit_empty/native.y -o "$scratch/parser.cr" > "$scratch/generate-$frontend.stdout" 2> "$scratch/generate-$frontend.stderr"
  test ! -s "$scratch/generate-$frontend.stdout"
  diff -u spec/fixtures/implicit_empty/native.warning "$scratch/generate-$frontend.stderr"
  if [[ "$frontend" == default ]]; then cp "$scratch/parser.cr" "$scratch/parser-default.cr"; else diff -u "$scratch/parser-default.cr" "$scratch/parser.cr"; fi
  for backend in default logos; do
    generated_flags=(--error-trace)
    if [[ "$backend" == logos ]]; then generated_flags+=("-Duse_logos_generated_lexer"); fi
    crystal build "${generated_flags[@]}" "$scratch/parser.cr" -o "$scratch/$frontend-$backend"
    "$scratch/$frontend-$backend" > "$scratch/$frontend-$backend.txt"
    diff -u spec/fixtures/implicit_empty/native.expected "$scratch/$frontend-$backend.txt"
  done
done
echo "80 complete implicit-empty builder/diagnostic and dispatcher observations match Ruby in both frontends; four generated executions pass"
