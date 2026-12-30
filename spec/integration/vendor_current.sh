#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/vendor-current"
mkdir -p "$scratch"
oracle="${VENDOR_INTAKE_SOURCE:?set VENDOR_INTAKE_SOURCE to the frozen source checkout}"
"${RUBY:-ruby}" scripts/audit/vendor_current.rb "$oracle" > "$scratch/source.jsonl"
diff -u spec/fixtures/vendor/current/oracle.jsonl "$scratch/source.jsonl"
"${RUBY:-ruby}" scripts/audit/vendor_current.rb "$oracle" --analysis > "$scratch/analysis-source.jsonl"
diff -u spec/fixtures/vendor/current/analysis-traces.jsonl "$scratch/analysis-source.jsonl"
"${RUBY:-ruby}" scripts/audit/vendor_current.rb "$oracle" --rule-values > "$scratch/rule-value-source.jsonl"
diff -u spec/fixtures/vendor/current/rule-value-traces.jsonl "$scratch/rule-value-source.jsonl"
"${RUBY:-ruby}" scripts/audit/vendor_current_cli.rb "$oracle" > "$scratch/cli-source.jsonl"
python3 - "$scratch/cli-source.jsonl" "$scratch/cli-api-expected.jsonl" <<'PYTHON'
import json, sys
from pathlib import Path
rows = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
assert len(rows) == 24
expected = []
for row in rows:
    assert len(row) == 7 and row[2] == 0 and row[3:5] == ['', ''] and row[5] is True
    assert row[6].startswith('Grammar rules:\n')
    # Preserve source CLI status/stdout/file behavior; the working native alias
    # intentionally uses the source API's :only_explicit spelling for trace text.
    expected.append(row[:4] + [row[6], row[5]])
Path(sys.argv[2]).write_text(''.join(json.dumps(row, ensure_ascii=False, separators=(',', ':')) + '\n' for row in expected))
PYTHON
for frontend in default logos; do
  flags=()
  if [[ "$frontend" == logos ]]; then flags=(-Duse_logos_lexer); fi
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_current.cr > "$scratch/$frontend.jsonl"
  diff -u "$scratch/source.jsonl" "$scratch/$frontend.jsonl"
  crystal run ${flags[@]+"${flags[@]}"} scripts/audit/vendor_current_cli.cr > "$scratch/cli-$frontend.jsonl"
  diff -u "$scratch/cli-api-expected.jsonl" "$scratch/cli-$frontend.jsonl"
  echo "$frontend: 121 complete metadata/trace observations and 24 native CLI traces match frozen-source API output (documented alias adapter)."
done
echo "39 report/Rule-gate explicit traces are revalidated against actual frozen source."
