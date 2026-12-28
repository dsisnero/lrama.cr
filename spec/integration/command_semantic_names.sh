#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/command-semantic-names"
mkdir -p "$scratch"
export TMPDIR="${TMPDIR:-$scratch}"
"${RUBY:-ruby}" lrama/exe/lrama -o "$scratch/ast_node.c" spec/fixtures/cli_lifecycle/execution_source.y
"${CC:-cc}" -w "$scratch/ast_node.c" -o "$scratch/source"
"$scratch/source" > "$scratch/source.txt"
diff -u spec/fixtures/cli_lifecycle/execution_lalr.expected "$scratch/source.txt"
for frontend in default logos; do
  flags=(--error-trace)
  if [[ "$frontend" == logos ]]; then flags+=(-Duse_logos_lexer); fi
  crystal build "${flags[@]}" src/lrama/main.cr -o "$scratch/cli-$frontend"
  python3 scripts/audit/command_semantic_names.py "$scratch/cli-$frontend" "$frontend" > "$scratch/$frontend.json"
  for scenario in parser lexer semantic-module logos-token repeated-prefix mixed-family empty numeric core-prefix ordinary external-lexer; do
    for backend in default logos; do
      generated_flags=(--error-trace)
      if [[ "$backend" == logos ]]; then generated_flags+=(-Duse_logos_generated_lexer); fi
      directory="$scratch/$scenario"
      binary="$directory/$frontend-$backend"
      crystal build "${generated_flags[@]}" "$directory/$frontend.cr" -o "$binary"
      python3 - "$binary" "$binary.txt" <<'PYRUN'
from pathlib import Path
import subprocess,sys
result = subprocess.run([sys.argv[1]],capture_output=True,text=True,check=True,timeout=30)
assert not result.stderr, result.stderr
assert result.stdout == '(add 12 30)\nstatus=0\n', result.stdout
Path(sys.argv[2]).write_text(result.stdout)
PYRUN
    done
  done
done
echo "Eleven declared-type naming cases execute 44 typed AST parses across both frontends/backends; repeated prefixes and external-lexer controls pass."

python3 scripts/audit/command_semantic_names_boundary.py
