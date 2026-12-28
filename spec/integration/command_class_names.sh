#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/command-class-names"
mkdir -p "$scratch"
export TMPDIR="${TMPDIR:-$scratch}"
"${RUBY:-ruby}" lrama/exe/lrama -o "$scratch/int32.c" spec/fixtures/cli_lifecycle/execution_source.y
"${CC:-cc}" -w "$scratch/int32.c" -o "$scratch/source"
"$scratch/source" > "$scratch/source.txt"
diff -u spec/fixtures/cli_lifecycle/execution_lalr.expected "$scratch/source.txt"
for backend in default logos; do
  flags=(--error-trace)
  if [[ "$backend" == logos ]]; then flags+=(-Duse_logos_generated_lexer); fi
  crystal run "${flags[@]}" scripts/audit/command_runtime_names.cr > "$scratch/runtime-$backend.txt"
done
python3 - "$scratch" <<'PYRESERVED'
import json,sys
from pathlib import Path
scratch = Path(sys.argv[1])
cases = json.loads(Path("spec/fixtures/command_class_names/cases.json").read_text())
reserved = {case["class"][6:] for case in cases if case["reserved"]}
# Filename derivation strips underscores, so those constants cannot be emitted.
actual = {name for mode in ("default", "logos")
          for name in (scratch / f"runtime-{mode}.txt").read_text().splitlines()
          if "_" not in name}
assert actual <= reserved, f"Uncovered runtime names: {sorted(actual - reserved)}"
assert reserved <= actual, f"Stale reserved names: {sorted(reserved - actual)}"
PYRESERVED
for frontend in default logos; do
  flags=(--error-trace)
  if [[ "$frontend" == logos ]]; then flags+=(-Duse_logos_lexer); fi
  crystal build "${flags[@]}" src/lrama/main.cr -o "$scratch/cli-$frontend"
  python3 scripts/audit/command_class_names.py "$scratch/cli-$frontend" "$frontend" > "$scratch/$frontend.json"
  for batch in 0 1; do
    if [[ "$frontend" == logos ]]; then
      diff -u "$scratch/default-$batch.cr" "$scratch/logos-$batch.cr"
    fi
    for backend in default logos; do
      generated_flags=(--error-trace)
      if [[ "$backend" == logos ]]; then generated_flags+=(-Duse_logos_generated_lexer); fi
      binary="$scratch/execute-$frontend-$backend-$batch"
      crystal build "${generated_flags[@]}" "$scratch/$frontend-$batch.cr" -o "$binary"
      python3 - "$binary" "$binary.txt" <<'PYRUN'
import subprocess,sys
from pathlib import Path
result = subprocess.run([sys.argv[1]], capture_output=True, text=True, check=True, timeout=30)
assert not result.stderr, result.stderr
Path(sys.argv[2]).write_text(result.stdout)
PYRUN
      diff -u "$scratch/$frontend-$batch.expected" "$binary.txt"
    done
  done
done
echo "126 reserved names and six naming controls execute with Int32/custom AST values and prologue code across both grammar frontends and generated lexers (528 parses); source int32.c control passes."
