#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
mkdir -p temp
scratch=$(mktemp -d "$PWD/temp/example-snapshots.XXXXXX")
failures=0
for name in minilang ical; do
  flags=()
  if [[ "$name" == ical ]]; then flags=(-e); fi
  crystal run src/lrama/main.cr -- ${flags[@]+"${flags[@]}"} "examples/$name.crg" -o "$scratch/${name}_parser.cr"
  python3 - "$scratch/${name}_parser.cr" "examples/${name}_parser.cr" <<'PY' || failures=1
import difflib
import os
from pathlib import Path
import sys
def normalize(path):
    text = Path(path).read_text()
    runtime = os.path.relpath(Path('src/lrama/runtime').resolve(), Path(path).resolve().parent)
    text = text.replace(f'require "{runtime}"', 'require "<runtime>"')
    return '\n'.join(line.rstrip() for line in text.splitlines()).rstrip() + '\n'
actual, expected = map(normalize, sys.argv[1:])
if actual != expected:
    print(''.join(difflib.unified_diff(expected.splitlines(True), actual.splitlines(True), fromfile=sys.argv[2], tofile='current generator')))
    sys.exit(1)
PY
done
test "$failures" -eq 0
echo "Tracked MiniLang/iCalendar parser snapshots match documented generation (runtime path/trailing whitespace normalized)."
