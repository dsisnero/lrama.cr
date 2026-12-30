#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
scratch="${1:?pass the scratch directory containing fresh frontend probes}"
oracle="${2:?pass the frozen source checkout}"
cases=spec/fixtures/vendor/inline_source_lines.json
mkdir -p "$scratch/diagnostics"
for index in 0 1; do
  for kind in source default logos; do
    projection=-
    if [[ "$kind" != source ]]; then
      projection="$scratch/diagnostics/$kind-$index.json"
      "$scratch/probe-$kind" "$projection" "$index" c "$cases"
    fi
    output="$scratch/diagnostics/$kind-$index.c"
    "${RUBY:-ruby}" scripts/audit/vendor_inline_execution.rb "$output" "$oracle" "$index" "$projection" "$cases"
    if "${CC:-cc}" -std=c99 -Werror=implicit-function-declaration -fsyntax-only "$output" > "$output.stderr" 2>&1; then
      echo "Expected the deliberate missing helper to fail C compilation" >&2
      exit 1
    fi
    python3 - "$cases" "$index" "$output.stderr" <<'PY'
from pathlib import Path
import json,re,sys
entry=json.loads(Path(sys.argv[1]).read_text())[int(sys.argv[2])]
text=Path(sys.argv[3]).read_text()
pattern=r'inline_execution\.y:'+str(entry['line'])+r':[^\n]*error:[^\n]*'+entry['missing']
assert re.search(pattern,text), (entry['name'],pattern,text)
PY
  done
done
echo "Six source/default/Logos C diagnostics retain the helper and caller source lines."
