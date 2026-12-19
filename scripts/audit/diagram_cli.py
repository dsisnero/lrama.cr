"""Check the complete generated HTML link graph and executable parser in an isolated directory."""
import pathlib
import subprocess
import sys
from html.parser import HTMLParser
import xml.etree.ElementTree as ET


class DiagramPage(HTMLParser):
    def __init__(self):
        super().__init__()
        self.ids, self.targets, self.svg, self.forbidden = [], [], 0, []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if 'id' in attrs:
            self.ids.append(attrs['id'])
        if attrs.get('href', '').startswith('#'):
            self.targets.append(attrs['href'][1:])
        if tag == 'svg':
            self.svg += 1
        if tag in ('script', 'pre', 'details'):
            self.forbidden.append(tag)


binary = pathlib.Path(sys.argv[1]).resolve()
directory = pathlib.Path(sys.argv[2]).resolve()
directory.mkdir(parents=True, exist_ok=True)
source = '%{\nrequire "../../../src/lrama/runtime"\n%}\n%token ID\n%lexer { token ID /[a-z]+/ string }\n%%\nstart: value; value: ID | %empty;\n%%\n["abc", ""].each { |input| puts Parser.new(false).parse(ParserLexer.new(input)) }\n'
(directory / 'input.y').write_text(source)
for options, filename in [(['--diagram=linked.html'], 'linked.html'), (['--diagram'], 'diagram.html')]:
    process = subprocess.run([str(binary), *options, '-o', 'parser.cr', 'input.y'], cwd=directory, text=True, capture_output=True)
    assert process.returncode == 0, process.stderr
    html = (directory / filename).read_text()
    page = DiagramPage()
    page.feed(html)
    assert page.svg == 3 and not page.forbidden
    assert len(page.ids) == len(set(page.ids))
    assert not set(page.targets) - set(page.ids)
    assert {'rule-start', 'rule-value', 'rule-accept'} <= set(page.targets)
    assert 'Referenced by:' in html
    # Parse every full SVG, including its namespace and escaped labels.
    import re
    for svg in re.findall(r'<svg\b.*?</svg>', html, re.S):
        assert ET.fromstring(svg).tag == '{http://www.w3.org/2000/svg}svg'
assert (directory / 'parser.cr').is_file()
for backend in ('default', 'logos'):
    executable = directory / backend
    arguments = ['crystal', 'build', str(directory / 'parser.cr'), '-o', str(executable)]
    if backend == 'logos':
        arguments.append('-Duse_logos_generated_lexer')
    subprocess.run(arguments, check=True)
    parsed = subprocess.run([str(executable)], text=True, capture_output=True, check=True)
    assert parsed.stdout == '0\n0\n', parsed.stdout

print('Diagram CLI paths and complete link graph pass.')
