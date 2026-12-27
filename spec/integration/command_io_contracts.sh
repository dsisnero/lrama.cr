#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/command-io-contracts"
mkdir -p "$scratch"
ruby scripts/audit/command_io_contracts.rb lrama > "$scratch/source.jsonl"
diff -u spec/fixtures/command_io/oracle.jsonl "$scratch/source.jsonl"
ruby scripts/audit/command_io_contracts.rb lrama --boundaries > "$scratch/source-boundaries.jsonl"
diff -u spec/fixtures/command_io/source-boundaries.jsonl "$scratch/source-boundaries.jsonl"
python3 scripts/audit/command_io_cli.py ruby > "$scratch/source-cli.jsonl"
diff -u spec/fixtures/command_io/source-cli.jsonl "$scratch/source-cli.jsonl"
for name in 42-parser 007; do
  ruby lrama/exe/lrama -o "$scratch/$name.c" spec/fixtures/cli_lifecycle/execution_source.y
  "${CC:-cc}" -w "$scratch/$name.c" -o "$scratch/source-$name"
  "$scratch/source-$name" > "$scratch/source-$name.txt"
  diff -u spec/fixtures/cli_lifecycle/execution_lalr.expected "$scratch/source-$name.txt"
done
for frontend in default logos; do
  flags=(--error-trace)
  if [[ "$frontend" == logos ]]; then flags+=(-Duse_logos_lexer); fi
  crystal build "${flags[@]}" scripts/audit/command_io_contracts.cr -o "$scratch/probe-$frontend"
  "$scratch/probe-$frontend" > "$scratch/$frontend.jsonl"
  diff -u spec/fixtures/command_io/oracle.jsonl "$scratch/$frontend.jsonl"
  "$scratch/probe-$frontend" --boundaries > "$scratch/$frontend-boundaries.jsonl"
  diff -u spec/fixtures/command_io/native-boundaries.jsonl "$scratch/$frontend-boundaries.jsonl"
  crystal build "${flags[@]}" src/lrama/main.cr -o "$scratch/cli-$frontend"
  python3 scripts/audit/command_io_cli.py "$scratch/cli-$frontend" > "$scratch/$frontend-cli.jsonl"
  diff -u spec/fixtures/command_io/native-cli.jsonl "$scratch/$frontend-cli.jsonl"
  for name in parser 42-parser 007; do
    case "$name" in
      parser) class_name=Parser ;;
      42-parser) class_name=Parser42Parser ;;
      007) class_name=Parser007 ;;
    esac
    sed -e "s/parser = Parser.new/parser = $class_name.new/" -e "s/ParserLexer.new/${class_name}Lexer.new/" \
      spec/fixtures/cli_lifecycle/execution_native.y > "$scratch/input.y"
    if [[ "$name" == 007 ]]; then
      "$scratch/cli-$frontend" -o "$scratch/$name.cr" - virtual.y < "$scratch/input.y"
    else
      "$scratch/cli-$frontend" -o "$scratch/$name.cr" "$scratch/input.y"
    fi
    for backend in default logos; do
      generated_flags=(--error-trace)
      if [[ "$backend" == logos ]]; then generated_flags+=(-Duse_logos_generated_lexer); fi
      crystal build "${generated_flags[@]}" "$scratch/$name.cr" -o "$scratch/execute-$name-$frontend-$backend"
      "$scratch/execute-$name-$frontend-$backend" > "$scratch/execute-$name-$frontend-$backend.txt"
      diff -u spec/fixtures/cli_lifecycle/execution_lalr.expected "$scratch/execute-$name-$frontend-$backend.txt"
    done
  done
done
echo "11 complete Command IO records and nine native boundaries match each frontend; actual CLI failures preserve output; two source C and twelve native parsers execute ordinary/digit-leading output paths."
