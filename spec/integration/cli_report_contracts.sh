#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/cli-report-contracts"
mkdir -p "$scratch"
ruby_command="${RUBY:-ruby}"
if [[ -z "${RUBY:-}" && -x "$HOME/.local/share/mise/installs/ruby/latest/bin/ruby" ]]; then
  ruby_command="$HOME/.local/share/mise/installs/ruby/latest/bin/ruby"
fi
"$ruby_command" scripts/audit/cli_report_contracts.rb lrama > "$scratch/source.jsonl" 2> "$scratch/source.stderr"
diff -u spec/fixtures/cli_report_contracts/oracle.jsonl "$scratch/source.jsonl"
"$ruby_command" scripts/audit/cli_report_contracts.rb lrama --boundaries > "$scratch/source-boundaries.jsonl" 2> "$scratch/source-boundaries.stderr"
diff -u spec/fixtures/cli_report_contracts/source-boundaries.jsonl "$scratch/source-boundaries.jsonl"
for frontend in default logos; do
  flags=(--error-trace)
  if [[ "$frontend" == logos ]]; then flags+=("-Duse_logos_lexer"); fi
  crystal run "${flags[@]}" scripts/audit/cli_report_contracts.cr > "$scratch/$frontend.jsonl" 2> "$scratch/$frontend.stderr"
  diff -u spec/fixtures/cli_report_contracts/oracle.jsonl "$scratch/$frontend.jsonl"
  crystal build "${flags[@]}" scripts/audit/cli_report_contracts.cr -o "$scratch/probe-$frontend"
  "$scratch/probe-$frontend" --boundaries > "$scratch/$frontend-boundaries.jsonl" 2> "$scratch/$frontend-boundaries.stderr"
  diff -u spec/fixtures/cli_report_contracts/native-boundaries.jsonl "$scratch/$frontend-boundaries.jsonl"
done
echo "70 reporter/tracer/logger/duration/command observations and five explicit boundaries match source in both frontends"
