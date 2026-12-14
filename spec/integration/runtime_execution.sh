#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/runtime-execution"
mkdir -p "$scratch"
ruby_command="${RUBY:-ruby}"
if [[ -z "${RUBY:-}" && -x "$HOME/.local/share/mise/installs/ruby/latest/bin/ruby" ]]; then
  ruby_command="$HOME/.local/share/mise/installs/ruby/latest/bin/ruby"
fi
for mode in lalr ielr; do
  : > "$scratch/reference-$mode.txt"
  for name in hooks midrule recovery; do
    python3 - "$mode" "$name" "$scratch" <<'PY'
from pathlib import Path
import sys
mode, name, scratch = sys.argv[1:]
text = Path(f'spec/fixtures/runtime_execution/{name}-source.y').read_text()
if mode == 'ielr': text = text.replace('%}\n', '%}\n%define lr.type ielr\n', 1)
Path(f'{scratch}/{name}-{mode}.y').write_text(text)
PY
    "$ruby_command" lrama/exe/lrama -o "$scratch/$name-$mode.c" "$scratch/$name-$mode.y"
    "${CC:-cc}" -w "$scratch/$name-$mode.c" -o "$scratch/$name-$mode"
    "$scratch/$name-$mode" >> "$scratch/reference-$mode.txt"
  done
  mode_flags=()
  if [[ "$mode" == ielr ]]; then mode_flags=(--ielr); fi
  for frontend in default logos; do
    flags=(--error-trace)
    if [[ "$frontend" == logos ]]; then flags+=("-Duse_logos_lexer"); fi
    crystal run "${flags[@]}" scripts/audit/runtime_execution.cr -- "$scratch/program.cr" ${mode_flags[@]+"${mode_flags[@]}"}
    if [[ "$frontend" == default ]]; then cp "$scratch/program.cr" "$scratch/program-$mode-default.cr"; else diff -u "$scratch/program-$mode-default.cr" "$scratch/program.cr"; fi
    for backend in default logos; do
      generated_flags=(--error-trace)
      if [[ "$backend" == logos ]]; then generated_flags+=("-Duse_logos_generated_lexer"); fi
      binary="$scratch/$mode-$frontend-$backend"
      crystal build "${generated_flags[@]}" "$scratch/program.cr" -o "$binary"
      python3 - "$binary" "$binary.txt" <<'PY'
from pathlib import Path
import subprocess, sys
result = subprocess.run([sys.argv[1]], capture_output=True, text=True, timeout=30, check=True)
assert not result.stderr, result.stderr
Path(sys.argv[2]).write_text(result.stdout)
PY
      diff -u spec/fixtures/runtime_execution/program.expected "$binary.txt"
      python3 - "$binary.txt" "$scratch/reference-$mode.txt" <<'PY'
from pathlib import Path
import json, sys
cases = json.loads(Path('spec/fixtures/runtime_execution/cases.json').read_text())
headers = {case['name'] for case in cases}
sections = {}
current = None
for line in Path(sys.argv[1]).read_text().splitlines(keepends=True):
    if line.rstrip('\n') in headers:
        current = line.rstrip('\n')
        sections[current] = ''
    assert current is not None
    sections[current] += line
assert set(sections) == headers
actual = ''.join(sections[name] for name in ['hooks', 'midrule-hooks', 'recovery-hooks'])
assert actual == Path(sys.argv[2]).read_text(), actual
PY
    done
  done
done
echo "15 runtime scenarios / 24 parses pass across eight programs; complete default, midrule/location and recovery hook traces match six source-generated C programs"
