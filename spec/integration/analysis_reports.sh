#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/analysis-reports"
mkdir -p "$scratch"
ruby_command="${RUBY:-ruby}"
if [[ -z "${RUBY:-}" && -x "$HOME/.local/share/mise/installs/ruby/latest/bin/ruby" ]]; then
  ruby_command="$HOME/.local/share/mise/installs/ruby/latest/bin/ruby"
fi
"$ruby_command" scripts/audit/analysis_reports.rb > "$scratch/old-pin.jsonl"
# Only explicit-rule trace semantics moved to the frozen intake source. All
# report/annotation/other-trace rows retain their actual ordinary-pin oracle.
python3 - "$scratch/old-pin.jsonl" spec/fixtures/vendor/current/analysis-traces.jsonl "$scratch/ruby.jsonl" <<'PYTHON'
import json, sys
from pathlib import Path
old = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
current = [json.loads(line) for line in Path(sys.argv[2]).read_text().splitlines()]
keys = lambda row: tuple(row[:4])
assert len(old) == 294 and len(current) == 36
assert all(row[0] == 'trace' and row[3] in ('explicit', 'both-rules') for row in current)
replacements = {keys(row): row for row in current}
assert len(replacements) == 36
assert set(replacements) == {keys(row) for row in old if row[0] == 'trace' and row[3] in ('explicit', 'both-rules')}
rows = [replacements[keys(row)] if row[0] == 'trace' and row[3] in ('explicit', 'both-rules') else row for row in old]
Path(sys.argv[3]).write_text(''.join(json.dumps(row, ensure_ascii=False, separators=(',', ':')) + '\n' for row in rows))
PYTHON
"$ruby_command" scripts/audit/analysis_reports_cli.rb > "$scratch/cli-ruby.jsonl"
for frontend in default logos; do
  flags=(--error-trace)
  if [[ "$frontend" == logos ]]; then flags+=("-Duse_logos_lexer"); fi
  crystal run "${flags[@]}" scripts/audit/analysis_reports.cr > "$scratch/$frontend.jsonl"
  diff -u "$scratch/ruby.jsonl" "$scratch/$frontend.jsonl"
  python3 - "$scratch/$frontend.jsonl" <<'PYTHON'
import json, sys
from pathlib import Path
rows = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
assert len(rows) == 294, len(rows)
for row in rows:
    if row[0] == 'report': assert row[-2:] == [True, True], row[:4]
PYTHON
  crystal run "${flags[@]}" scripts/audit/analysis_reports_cli.cr > "$scratch/cli-$frontend.jsonl"
  diff -u "$scratch/cli-ruby.jsonl" "$scratch/cli-$frontend.jsonl"
  for mode in lalr ielr; do
    report="$scratch/$mode-$frontend.output"
    crystal run "${flags[@]}" src/lrama/main.cr -- --define="lr.type=$mode" --report=all --report-file="$report" -o "$scratch/parser.cr" spec/fixtures/analysis_reports/native.y > "$scratch/generate-$mode-$frontend.stdout" 2> "$scratch/generate-$mode-$frontend.stderr"
    test ! -s "$scratch/generate-$mode-$frontend.stdout"
    test ! -s "$scratch/generate-$mode-$frontend.stderr"
    if [[ "$frontend" == default ]]; then
      cp "$scratch/parser.cr" "$scratch/parser-$mode-default.cr"
    else
      diff -u "$scratch/parser-$mode-default.cr" "$scratch/parser.cr"
      diff -u "$scratch/$mode-default.output" "$report"
    fi
    for backend in default logos; do
      generated_flags=(--error-trace)
      if [[ "$backend" == logos ]]; then generated_flags+=("-Duse_logos_generated_lexer"); fi
      binary="$scratch/$mode-$frontend-$backend"
      crystal build "${generated_flags[@]}" "$scratch/parser.cr" -o "$binary"
      python3 - "$binary" "$report" "$mode" <<'PY'
from pathlib import Path
import subprocess, sys, re
binary, report_path, mode = sys.argv[1:]
result = subprocess.run([binary], capture_output=True, text=True, timeout=30, check=True)
assert not result.stderr, result.stderr
lines = result.stdout.splitlines()
count = int(lines[0].split('=')[1])
report = Path(report_path).read_text()
ids = [int(x) for x in re.findall(r'^State (\d+)$', report, re.M)]
assert ids == list(range(count)), (ids,count)
expected = ['acd:0','bce:0','ace:0','bcd:0','acc:1'] if mode == 'ielr' else ['acd:0','bce:0','ace:1','bcd:1','acc:1']
assert lines[1:] == expected, lines
assert ('IELR Isocores\n' in report) == (mode == 'ielr')
if mode == 'ielr': assert 'Why it split' in report
Path(binary + '.txt').write_text(result.stdout)
PY
    done
  done
done
echo "258 old-pin observations plus 36 frozen-current explicit traces and 50 old-pin CLI workflows match Ruby per frontend; eight generated programs tie report state IDs to 40 parse outcomes"
