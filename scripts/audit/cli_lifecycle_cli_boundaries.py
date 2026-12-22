from pathlib import Path
import json
import subprocess
import sys

scratch = Path('temp/cli-lifecycle/boundaries')
scratch.mkdir(parents=True, exist_ok=True)
source_mode = sys.argv[1] == 'source'
command = [sys.argv[2], 'lrama/exe/lrama'] if source_mode else [sys.argv[1]]


def stderr_class(kind, stderr):
    if kind == 'debug':
        if not stderr:
            return 'empty'
        return 'parser-trace' if stderr.startswith('read ') else 'other'
    if kind == 'skeleton':
        if 'No such file or directory' in stderr:
            return 'missing-template'
        if 'Custom skeletons are not supported' in stderr:
            return 'unsupported-custom'
        return 'other'
    return None


for case in json.loads(Path('spec/fixtures/cli_lifecycle/cli_boundaries.json').read_text()):
    args = list(case['args'])
    input_path = None
    output_path = None
    header_path = None
    if 'source' in case:
        input_path = scratch / (case['name'] + '.y')
        output_path = scratch / (case['name'] + '.out.c')
        header_path = scratch / (case['name'] + '.out.h')
        input_path.write_text(case['source'])
        output_path.write_text('existing output\n')
        if header_path.exists():
            header_path.unlink()
        args += ['-o', str(output_path), str(input_path)]
    result = subprocess.run(command + args, capture_output=True, text=True, timeout=30)
    kind = case.get('kind', 'full')
    if kind == 'debug':
        record = [
            case['name'],
            result.returncode,
            result.stdout,
            stderr_class(kind, result.stderr),
            output_path.exists() and output_path.read_text() != 'existing output\n',
        ]
    elif kind == 'skeleton':
        record = [
            case['name'],
            result.returncode,
            result.stdout,
            stderr_class(kind, result.stderr),
            output_path.exists() and output_path.read_text() != 'existing output\n',
        ]
    elif kind == 'header':
        record = [
            case['name'],
            result.returncode,
            result.stdout,
            result.stderr,
            output_path.exists() and output_path.read_text() != 'existing output\n',
            header_path.exists(),
            header_path.exists() and header_path.stat().st_size > 0,
        ]
    elif kind == 'cst':
        changed = output_path.exists() and output_path.read_text() != 'existing output\n'
        cst_enabled = changed and 'CST_ENABLED = true' in output_path.read_text()
        record = [case['name'], result.returncode, result.stdout, result.stderr, changed, cst_enabled]
    else:
        record = [case['name'], result.returncode, result.stdout, result.stderr]
    print(json.dumps(record, separators=(',', ':'), ensure_ascii=False))
