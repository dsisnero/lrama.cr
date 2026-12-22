from pathlib import Path
import json
import re
import subprocess
import sys

scratch = Path('temp/cli-lifecycle/cli')
scratch.mkdir(parents=True, exist_ok=True)
source_mode = sys.argv[1] == 'source'
command = [sys.argv[2], 'lrama/exe/lrama'] if source_mode else [sys.argv[1]]
extension = '.c' if source_mode else '.cr'


def extract_array(text, pattern):
    match = re.search(pattern, text, re.S | re.M)
    return [int(value) for value in re.findall(r'-?\d+', match.group(1))] if match else None


def source_projection(text):
    def int_define(name):
        match = re.search(r'^#define\s+' + name + r'\s+(-?\d+)', text, re.M)
        return int(match.group(1)) if match else None

    return {
        'final': int_define('YYFINAL'),
        'last': int_define('YYLAST'),
        'states': int_define('YYNSTATES'),
        'pact': extract_array(text, r'static const [^\n]+\s+yypact\[\]\s*=\s*\{(.*?)\};'),
        'defact': extract_array(text, r'static const [^\n]+\s+yydefact\[\]\s*=\s*\{(.*?)\};'),
        'pgoto': extract_array(text, r'static const [^\n]+\s+yypgoto\[\]\s*=\s*\{(.*?)\};'),
        'defgoto': extract_array(text, r'static const [^\n]+\s+yydefgoto\[\]\s*=\s*\{(.*?)\};'),
        'table': extract_array(text, r'static const [^\n]+\s+yytable\[\]\s*=\s*\{(.*?)\};'),
        'check': extract_array(text, r'static const [^\n]+\s+yycheck\[\]\s*=\s*\{(.*?)\};'),
        'r1': extract_array(text, r'static const [^\n]+\s+yyr1\[\]\s*=\s*\{(.*?)\};'),
        'r2': extract_array(text, r'static const [^\n]+\s+yyr2\[\]\s*=\s*\{(.*?)\};'),
        'locations': 'yychar = yylex (&yylval, &yylloc);' in text,
        'error_recovery': '#ifndef YYERROR_RECOVERY_ENABLED' in text,
    }


def native_projection(text):
    def int_value(name):
        match = re.search(r'^\s*' + name + r'\s*=\s*(-?\d+)', text, re.M)
        return int(match.group(1)) if match else None

    def array(name):
        return extract_array(text, r'^\s*' + name + r'\s*=\s*\[(.*?)\]')

    pact = array('YYPACT')
    return {
        'final': int_value('YYFINAL'),
        'last': int_value('YYLAST'),
        'states': len(pact) if pact is not None else None,
        'pact': pact,
        'defact': array('YYDEFACT'),
        'pgoto': array('YYPGOTO'),
        'defgoto': array('YYDEFGOTO'),
        'table': array('YYTABLE'),
        'check': array('YYCHECK'),
        'r1': array('YYR1'),
        'r2': array('YYR2'),
        'locations': bool(re.search(r'^\s*HAS_LOCATIONS\s*=\s*true', text, re.M)),
        'error_recovery': bool(re.search(r'^\s*ERROR_RECOVERY\s*=\s*true', text, re.M)),
    }


def report_projection(path):
    if not path.exists():
        return [False, None, None]
    text = path.read_text()
    states = re.findall(r'^State (\d+)$', text, re.M)
    return [True, 'IELR Isocores\n' in text, [int(state) for state in states]]


for case in json.loads(Path('spec/fixtures/cli_lifecycle/cli.json').read_text()):
    input_path = scratch / (case['name'] + '.y')
    output_path = scratch / (case['name'] + extension)
    explicit_report = scratch / (case['name'] + '.report')
    default_report = scratch / (case['name'] + '.output')
    args = [arg.replace('{report}', str(explicit_report)) for arg in case['args']]
    use_stdin = case.get('stdin', False)
    if not use_stdin:
        input_path.write_text(case['source'])
    output_path.write_text('existing output\n')
    for report_path in (explicit_report, default_report):
        report_path.unlink(missing_ok=True)
    arguments = command + args + ['-o', str(output_path)]
    if use_stdin:
        arguments += ['-', str(input_path)]
    else:
        arguments += [str(input_path)]
    result = subprocess.run(
        arguments,
        input=case['source'] if use_stdin else None,
        capture_output=True,
        text=True,
        timeout=30,
    )
    assert result.returncode == case['status'], (case['name'], result.returncode, result.stdout, result.stderr)
    exists = output_path.exists()
    content = output_path.read_text() if exists else None
    replaced = exists and content != 'existing output\n'
    projection = None
    if replaced:
        projection = source_projection(content) if source_mode else native_projection(content)
    record = [
        case['name'],
        result.returncode,
        result.stdout,
        result.stderr,
        exists,
        replaced,
        projection,
        report_projection(default_report),
        report_projection(explicit_report),
    ]
    print(json.dumps(record, separators=(',', ':'), ensure_ascii=False))
