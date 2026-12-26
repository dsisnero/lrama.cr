#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/c1-token-profiles"
mkdir -p "$scratch"
frontends=(default logos)
backends=(default logos)
if [[ "${1:-}" == --red ]]; then frontends=(default); backends=(default); fi
failures=0
for lr_type in lalr ielr; do
  ruby lrama/exe/lrama --define=lr.type=$lr_type -o "$scratch/source-$lr_type.c" spec/fixtures/token_profile_correctness/source.y
  "${CC:-cc}" -w "$scratch/source-$lr_type.c" -o "$scratch/source-$lr_type"
  "$scratch/source-$lr_type" > "$scratch/source-$lr_type.jsonl"
  diff -u spec/fixtures/token_profile_correctness/source.expected.jsonl "$scratch/source-$lr_type.jsonl"
done
for frontend in "${frontends[@]}"; do
  flags=(--error-trace)
  if [[ "$frontend" == logos ]]; then flags+=(-Duse_logos_lexer); fi
  crystal build "${flags[@]}" src/lrama/main.cr -o "$scratch/cli-$frontend"
  for extension in y crg; do
    for lr_type in lalr ielr; do
      label="$extension-$lr_type-$frontend"
      sed "s/@LR_TYPE@/$lr_type/g" "spec/fixtures/token_profile_correctness/grammar.$extension" > "$scratch/input.$extension"
      "$scratch/cli-$frontend" -o "$scratch/parser.cr" "$scratch/input.$extension"
      cp spec/fixtures/token_profile_correctness/driver.cr "$scratch/driver.cr"
      cp "$scratch/parser.cr" "$scratch/parser-$label.cr"
      for backend in "${backends[@]}"; do
        generated_flags=(--error-trace)
        if [[ "$backend" == logos ]]; then generated_flags+=(-Duse_logos_generated_lexer); fi
        crystal build "${generated_flags[@]}" "$scratch/driver.cr" -o "$scratch/run-$label-$backend"
        "$scratch/run-$label-$backend" > "$scratch/$label-$backend.jsonl"
        if ! diff -u spec/fixtures/token_profile_correctness/expected.jsonl "$scratch/$label-$backend.jsonl"; then
          echo "FAIL: $label-$backend"
          failures=$((failures + 1))
        fi
      done
    done
  done
done
if [[ "$failures" != 0 ]]; then
  echo "$failures token-profile execution configurations failed"
  exit 1
fi
echo "LALR/IELR preserve maximal-munch and identity priority for .y/.crg, plain/custom lexer controls and both generated backends."
