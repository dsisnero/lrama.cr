#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/vendor-unit-cli"
mkdir -p "$scratch"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal build ${flags[@]+"${flags[@]}"} src/lrama/main.cr -o "$scratch/cli-$frontend"
  for value in false true bare; do
    define="--define=lr.eliminate-unit-rules=$value"
    if [[ "$value" == bare ]]; then define="--define=lr.eliminate-unit-rules"; fi
    "$scratch/cli-$frontend" "$define" -o "$scratch/ast.cr" spec/fixtures/semantic_values/ast.y
    if [[ "$value" == false ]]; then cp "$scratch/ast.cr" "$scratch/baseline-$frontend.cr"; else diff -u "$scratch/baseline-$frontend.cr" "$scratch/ast.cr"; fi
  done
  python3 - "$scratch/cli-$frontend" "$scratch/ast.cr" <<'PY'
import subprocess,sys
from pathlib import Path
result=subprocess.run([sys.argv[1],'--define=lr.eliminate-unit-rules=invalid','-o',sys.argv[2],'spec/fixtures/semantic_values/ast.y'],capture_output=True,text=True,timeout=30)
assert result.returncode==1,(result.returncode,result.stdout,result.stderr)
assert "invalid value for %define Boolean variable 'lr.eliminate-unit-rules'" in result.stderr,result.stderr
PY
  for backend in default logos; do
    flags=()
    if [[ "$backend" == logos ]]; then flags=(-Duse_logos_generated_lexer); fi
    crystal build ${flags[@]+"${flags[@]}"} "$scratch/baseline-$frontend.cr" -o "$scratch/$frontend-$backend"
    "$scratch/$frontend-$backend" > "$scratch/$frontend-$backend.txt"
    diff -u spec/fixtures/semantic_values/ast.expected "$scratch/$frontend-$backend.txt"
  done
  echo "$frontend: disabled/enabled/bare CLI output is identical; invalid flag rejected; typed AST executes with both lexer backends."
done
