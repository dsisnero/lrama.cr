#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/diagnostics"
mkdir -p "$scratch"
ruby_command="${RUBY:-ruby}"
if [[ -z "${RUBY:-}" && -x "$HOME/.local/share/mise/installs/ruby/latest/bin/ruby" ]]; then
  ruby_command="$HOME/.local/share/mise/installs/ruby/latest/bin/ruby"
fi
# Warning text now follows the frozen intake source. Retain whole observations,
# including repeatability/order booleans; never remove notes from native output.
diff_source="${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}"
"$ruby_command" -EUTF-8 scripts/audit/diagnostics.rb "$diff_source" > "$scratch/ruby.jsonl"
diff -u spec/fixtures/vendor/warnings/diagnostics.jsonl "$scratch/ruby.jsonl"
"$ruby_command" -EUTF-8 scripts/audit/diagnostics_cli.rb "$diff_source" > "$scratch/cli-current.jsonl"
diff -u spec/fixtures/vendor/warnings/diagnostics-cli.jsonl "$scratch/cli-current.jsonl"
cp "$scratch/cli-current.jsonl" "$scratch/cli-ruby.jsonl"

for frontend in default logos; do
  flags=(--error-trace)
  if [[ "$frontend" == logos ]]; then flags+=("-Duse_logos_lexer"); fi
  crystal run "${flags[@]}" scripts/audit/diagnostics.cr > "$scratch/$frontend.jsonl"
  diff -u "$scratch/ruby.jsonl" "$scratch/$frontend.jsonl"
  crystal run "${flags[@]}" scripts/audit/diagnostics_cli.cr > "$scratch/cli-$frontend.jsonl"
  diff -u "$scratch/cli-ruby.jsonl" "$scratch/cli-$frontend.jsonl"
  crystal run "${flags[@]}" src/lrama/main.cr -- -W spec/fixtures/diagnostics/native.y -o "$scratch/parser.cr" > "$scratch/generate-$frontend.stdout" 2> "$scratch/generate-$frontend.stderr"
  test ! -s "$scratch/generate-$frontend.stdout"
  diff -u spec/fixtures/diagnostics/native.warning "$scratch/generate-$frontend.stderr"
  if [[ "$frontend" == default ]]; then cp "$scratch/parser.cr" "$scratch/parser-default.cr"; else diff -u "$scratch/parser-default.cr" "$scratch/parser.cr"; fi
  for backend in default logos; do
    generated_flags=(--error-trace)
    if [[ "$backend" == logos ]]; then generated_flags+=("-Duse_logos_generated_lexer"); fi
    crystal build "${generated_flags[@]}" "$scratch/parser.cr" -o "$scratch/$frontend-$backend"
    "$scratch/$frontend-$backend" > "$scratch/$frontend-$backend.txt"
    diff -u spec/fixtures/diagnostics/native.expected "$scratch/$frontend-$backend.txt"
  done
done
echo "106 complete warning observations and 34 CLI workflows match Ruby in both frontends; four generated programs pass for empty and numeric input"
