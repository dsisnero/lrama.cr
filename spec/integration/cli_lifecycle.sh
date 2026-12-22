#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/cli-lifecycle"
mkdir -p "$scratch"
ruby_command="${RUBY:-ruby}"
if [[ -z "${RUBY:-}" && -x "$HOME/.local/share/mise/installs/ruby/latest/bin/ruby" ]]; then
  ruby_command="$HOME/.local/share/mise/installs/ruby/latest/bin/ruby"
fi

"$ruby_command" scripts/audit/cli_lifecycle_options.rb lrama > "$scratch/options-ruby.jsonl"
diff -u spec/fixtures/cli_lifecycle/oracle.jsonl "$scratch/options-ruby.jsonl"
"$ruby_command" scripts/audit/cli_lifecycle_options.rb lrama --boundaries > "$scratch/options-ruby-boundaries.jsonl"
diff -u spec/fixtures/cli_lifecycle/source-boundaries.jsonl "$scratch/options-ruby-boundaries.jsonl"
"$ruby_command" scripts/audit/cli_lifecycle_stdin.rb lrama > "$scratch/stdin-ruby.jsonl"
python3 scripts/audit/cli_lifecycle_cli.py source "$ruby_command" > "$scratch/cli-source.jsonl"
diff -u spec/fixtures/cli_lifecycle/cli-oracle.jsonl "$scratch/cli-source.jsonl"
python3 scripts/audit/cli_lifecycle_cli_boundaries.py source "$ruby_command" > "$scratch/source-cli-boundaries.jsonl"
diff -u spec/fixtures/cli_lifecycle/source-cli-boundaries.jsonl "$scratch/source-cli-boundaries.jsonl"

for frontend in default logos; do
  flags=(--error-trace)
  if [[ "$frontend" == logos ]]; then flags+=("-Duse_logos_lexer"); fi
  crystal run "${flags[@]}" scripts/audit/cli_lifecycle_options.cr > "$scratch/options-$frontend.jsonl"
  diff -u spec/fixtures/cli_lifecycle/oracle.jsonl "$scratch/options-$frontend.jsonl"
  crystal build "${flags[@]}" scripts/audit/cli_lifecycle_options.cr -o "$scratch/options-$frontend"
  "$scratch/options-$frontend" --boundaries > "$scratch/native-boundaries-$frontend.jsonl"
  diff -u spec/fixtures/cli_lifecycle/native-boundaries.jsonl "$scratch/native-boundaries-$frontend.jsonl"
  crystal run "${flags[@]}" scripts/audit/cli_lifecycle_stdin.cr > "$scratch/stdin-$frontend.jsonl"
  diff -u "$scratch/stdin-ruby.jsonl" "$scratch/stdin-$frontend.jsonl"
  crystal build "${flags[@]}" src/lrama/main.cr -o "$scratch/cli-$frontend"
  python3 scripts/audit/cli_lifecycle_cli.py "$scratch/cli-$frontend" > "$scratch/cli-$frontend.jsonl"
  diff -u "$scratch/cli-source.jsonl" "$scratch/cli-$frontend.jsonl"
  python3 scripts/audit/cli_lifecycle_cli_boundaries.py "$scratch/cli-$frontend" > "$scratch/native-cli-boundaries-$frontend.jsonl"
  diff -u spec/fixtures/cli_lifecycle/native-cli-boundaries.jsonl "$scratch/native-cli-boundaries-$frontend.jsonl"
done

for mode in default lalr ielr comma; do
  case "$mode" in
    default) flags=(); expected=execution_lalr.expected ;;
    lalr) flags=(--define=lr.type=lalr); expected=execution_lalr.expected ;;
    ielr) flags=(--define=lr.type=ielr); expected=execution_ielr.expected ;;
    comma) flags=(--define=lr.type=ielr,custom=value); expected=execution_lalr.expected ;;
  esac
  "$ruby_command" lrama/exe/lrama ${flags[@]+"${flags[@]}"} -o "$scratch/exec-source-$mode.c" spec/fixtures/cli_lifecycle/execution_source.y
  "${CC:-cc}" -w "$scratch/exec-source-$mode.c" -o "$scratch/exec-source-$mode"
  "$scratch/exec-source-$mode" > "$scratch/exec-source-$mode.txt"
  diff -u "spec/fixtures/cli_lifecycle/$expected" "$scratch/exec-source-$mode.txt"
  for frontend in default logos; do
    "$scratch/cli-$frontend" ${flags[@]+"${flags[@]}"} -o "$scratch/parser.cr" spec/fixtures/cli_lifecycle/execution_native.y
    if [[ "$frontend" == default ]]; then
      cp "$scratch/parser.cr" "$scratch/parser-$mode-default.cr"
    else
      diff -u "$scratch/parser-$mode-default.cr" "$scratch/parser.cr"
    fi
    for backend in default logos; do
      generated_flags=(--error-trace)
      if [[ "$backend" == logos ]]; then generated_flags+=("-Duse_logos_generated_lexer"); fi
      crystal build "${generated_flags[@]}" "$scratch/parser.cr" -o "$scratch/exec-$mode-$frontend-$backend"
      "$scratch/exec-$mode-$frontend-$backend" > "$scratch/exec-$mode-$frontend-$backend.txt"
      diff -u "spec/fixtures/cli_lifecycle/$expected" "$scratch/exec-$mode-$frontend-$backend.txt"
    done
  done
done

echo "55 option/lifecycle observations and 15 boundaries match both frontends; 17 CLI outcomes and 10 CLI boundaries match; four define modes execute in source C and sixteen native frontend/backend parsers with LALR/IELR distinction; stdin stays open."
