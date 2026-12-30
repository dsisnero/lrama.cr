#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/rule-values"
mkdir -p "$scratch"
"${RUBY:-ruby}" scripts/audit/rule_values.rb > "$scratch/old-pin.jsonl"
python3 - "$scratch/old-pin.jsonl" spec/fixtures/vendor/current/rule-value-traces.jsonl "$scratch/ruby.jsonl" <<'PYTHON'
import json, sys
from pathlib import Path
old = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
current = [json.loads(line) for line in Path(sys.argv[2]).read_text().splitlines()]
assert len(old) == 41 and len(current) == 3
assert all(row[0] == 'trace' and row[2] == 'only_explicit_rules' for row in current)
replacements = {tuple(row[:3]): row for row in current}
assert set(replacements) == {tuple(row[:3]) for row in old if row[0] == 'trace' and row[2] == 'only_explicit_rules'}
rows = [replacements[tuple(row[:3])] if row[0] == 'trace' and row[2] == 'only_explicit_rules' else row for row in old]
Path(sys.argv[3]).write_text(''.join(json.dumps(row, ensure_ascii=False, separators=(',', ':')) + '\n' for row in rows))
PYTHON
crystal run scripts/audit/rule_values.cr > "$scratch/default.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/default.jsonl"
crystal run -Duse_logos_lexer scripts/audit/rule_values.cr > "$scratch/logos.jsonl"
diff -u "$scratch/ruby.jsonl" "$scratch/logos.jsonl"
echo "38 old-pin Rule equality/display/diagnostic/trace observations plus three frozen-current explicit traces match Ruby in both frontends"
