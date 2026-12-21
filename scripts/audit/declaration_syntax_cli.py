from pathlib import Path
import json, subprocess, sys

scratch = Path('temp/declaration-syntax/cli')
scratch.mkdir(parents=True, exist_ok=True)
cases = json.loads(Path('spec/fixtures/declaration_syntax/cases.json').read_text())
statuses = {name: (0 if result[0] == "ok" else 1) for name, result in map(json.loads, Path("spec/fixtures/declaration_syntax/oracle.jsonl").read_text().splitlines())}
boundaries = {"nested-param", "accepted-parameters"}
for case in cases:
    if (case["name"] in boundaries) != ("--boundaries" in sys.argv):
        continue
    input_path = scratch / (case['name'] + '.y')
    output_path = scratch / (case['name'] + ('.c' if sys.argv[1] == 'source' else '.cr'))
    input_path.write_text(case['source'])
    output_path.unlink(missing_ok=True)
    command = [sys.argv[2], 'lrama/exe/lrama'] if sys.argv[1] == 'source' else [sys.argv[1]]
    result = subprocess.run(command + ['-o', str(output_path), str(input_path)], capture_output=True, text=True, timeout=30)
    exists = output_path.exists()
    nonempty = exists and output_path.stat().st_size > 0
    expected_status = 1 if sys.argv[1] != "source" and case["name"] in boundaries else statuses[case["name"]]
    assert result.returncode == expected_status, (case['name'], result.returncode, result.stderr)
    assert nonempty == (result.returncode == 0), (case['name'], exists, nonempty)
    print(json.dumps([case['name'], result.returncode, result.stdout, result.stderr, exists, nonempty], separators=(',', ':'), ensure_ascii=False))
