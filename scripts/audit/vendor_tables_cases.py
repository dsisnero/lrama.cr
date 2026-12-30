"""Build paired execution adapters; numeric token aliases keep source lexing explicit."""
import itertools
import json
import re
import sys
from pathlib import Path

cases = json.loads(Path('spec/fixtures/vendor/tables/cases.json').read_text())
extra_inputs = {
    'disabled-shift': ['px', 'qbe', 'qbd', 'pxbd', 'pxbe', '', 'qb', 'p'],
    'omitted-core': ['px', 'qrsbe', 'qrsbf', 'qrsbd', 'rrsbf', 'rrsbd', 'rrsbe', 'pxbd', 'pxbe', 'pxbf', '', 'qrsb'],
}
result = []
for case in cases:
    inputs = extra_inputs.get(case['name'], [entry[0] for entry in case['inputs']])
    assert inputs, case['name']
    # Repeat the accepted control after invalid inputs to verify parser reset.
    inputs = inputs + inputs[:1]
    for mode, keep, shuffled in itertools.product(['lalr', 'ielr'], [False, True], [False, True]):
        source = case['text'].replace('%%', f'%define lr.type {mode}\n%define lr.keep-unreachable-state {str(keep).lower()}\n%%', 1)
        characters = sorted(set(re.findall(r"'([^'\\])'", source)))
        def token(char):
            return f'TOK_{ord(char)}'
        native = re.sub(r"'([^'\\])'", lambda match: token(match[1]), source)
        lexing = '%lexer {\n' + ''.join(f' token {token(char)} /{re.escape(char)}/\n' for char in characters) + '}\n'
        declarations = '%token ' + ' '.join(map(token, characters)) + '\n' if characters else '%token TOK_UNDEFINED\n'
        if not characters:
            lexing = '%lexer {\n token TOK_UNDEFINED /./\n}\n'
        native = declarations + native.replace('%%', lexing + '%%', 1)
        result.append(dict(name=f"{case['name']}/{mode}/keep={keep}/shuffled={shuffled}",
                           source=source, native=native, named=False, shuffled=shuffled, inputs=inputs))
assert len(result) == len(cases) * 8
Path(sys.argv[1]).write_text(json.dumps(result, indent=2) + '\n')
