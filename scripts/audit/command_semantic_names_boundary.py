"""Keep opaque, undeclared prologue constants outside metadata-based naming claims."""
from pathlib import Path
import subprocess

scratch = Path('temp/command-semantic-names')
directory = scratch / 'opaque'
directory.mkdir(exist_ok=True)
text = Path('spec/fixtures/semantic_values/ast.y').read_text()
text = text.replace('../../src/lrama/runtime', '../../../src/lrama/runtime')
text = text.replace('%}', 'class Ast\nend\n%}', 1)
path = directory / 'input.y'
path.write_text(text)
for frontend in ('default', 'logos'):
    cli = scratch / f'cli-{frontend}'
    output = directory / 'ast.cr'
    result = subprocess.run([str(cli), '-o', str(output), str(path)],
                            capture_output=True, text=True, check=True, timeout=30)
    assert not result.stdout and not result.stderr
    assert 'class Ast <' in output.read_text()
    snapshot = directory / f'{frontend}.cr'
    snapshot.write_bytes(output.read_bytes())
    for backend in ('default', 'logos'):
        args = ['crystal', 'build', str(snapshot), '-o', str(directory / 'unexpected')]
        if backend == 'logos':
            args.append('-Duse_logos_generated_lexer')
        result = subprocess.run(args, capture_output=True, text=True, check=False, timeout=120)
        assert result.returncode != 0
        assert 'superclass mismatch for class Ast' in result.stderr, result.stderr
        (directory / f'{frontend}-{backend}.stderr').write_text(result.stderr)
print('Four opaque-prologue compile boundaries remain explicit; no arbitrary code scanning is claimed.')
