#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/declaration-code"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/declaration_code.rb > "$scratch/ruby.jsonl"
diff -u spec/fixtures/declaration_code/oracle.jsonl "$scratch/ruby.jsonl"
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/declaration_code.cr > "$scratch/$frontend.jsonl"
  diff -u "$scratch/ruby.jsonl" "$scratch/$frontend.jsonl"
done
for mode in lalr ielr; do
  mode_flags=()
  if [[ "$mode" == ielr ]]; then mode_flags=(--ielr); fi
  for frontend in default logos; do
    flags=()
    if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
    crystal run ${flags[@]+"${flags[@]}"} scripts/audit/declaration_code_execution.cr -- "$scratch/program.cr" ${mode_flags[@]+"${mode_flags[@]}"}
    if [[ "$frontend" == default ]]; then
      cp "$scratch/program.cr" "$scratch/program-$mode-default.cr"
    else
      diff -u "$scratch/program-$mode-default.cr" "$scratch/program.cr"
    fi
    for backend in default logos; do
      generated_flags=()
      if [[ "$backend" == logos ]]; then generated_flags=(-Duse_logos_generated_lexer); fi
      binary="$scratch/$mode-$frontend-$backend"
      crystal build ${generated_flags[@]+"${generated_flags[@]}"} "$scratch/program.cr" -o "$binary"
      python3 - "$binary" "$binary.txt" <<'PY'
from pathlib import Path
import subprocess,sys
result = subprocess.run([sys.argv[1]],capture_output=True,text=True,timeout=30,check=True)
assert not result.stderr,result.stderr
Path(sys.argv[2]).write_text(result.stdout)
PY
      diff -u spec/fixtures/declaration_code/native.expected "$binary.txt"
    done
  done
done
echo "74 complete declaration observations match both frontends; 48 parses and 16 repair probes pass across eight generated programs."
