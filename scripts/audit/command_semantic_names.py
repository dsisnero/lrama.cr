"""Generate maintained typed naming consumers through the actual CLI."""
import json
from pathlib import Path
import re
import subprocess
import sys

cli, frontend = sys.argv[1:]
cases = json.loads(Path('spec/fixtures/command_semantic_names/cases.json').read_text())
template = Path('spec/fixtures/semantic_values/ast.y').read_text()
scratch = Path('temp/command-semantic-names')
for case in cases:
    directory = scratch / case['id']
    directory.mkdir(parents=True, exist_ok=True)
    name = case['expected']
    text = template.replace('../../src/lrama/runtime', '../../../src/lrama/runtime')
    text = text.replace('AstNode', case['types'][0])
    for index, extra in enumerate(case['types'][1:]):
        text = text.replace('%}', f'class {extra}\nend\n%}}', 1)
        text = text.replace('%token PLUS', f'%token <{extra}> EXTRA{index}\n%token PLUS', 1)
    if case.get('lexer', True):
        text = text.replace('status = Ast.new.parse(AstLexer.new', f'status = {name}.new.parse({name}Lexer.new')
    else:
        text = re.sub(r'%lexer \{.*?\n\}\n', '', text, flags=re.S)
        lexer = f'''class ExternalInputLexer
  include {name}SemanticTypes::Lexer
  @offset = 0
  def next_token : {name}SemanticTypes::Token
    @offset += 1
    case @offset
    when 1 then {name}SemanticTypes::Token.new({name}::YYSYMBOL_NUM, 12)
    when 2 then {name}SemanticTypes::Token.new({name}::YYSYMBOL_PLUS)
    when 3 then {name}SemanticTypes::Token.new({name}::YYSYMBOL_NUM, 30)
    else {name}SemanticTypes::Token.new({name}::YYEOF)
    end
  end
end
'''
        text = text.replace('status = Ast.new.parse(AstLexer.new("12 + 30"))', lexer + f'status = {name}.new.parse(ExternalInputLexer.new)')
    path = directory / 'input.y'
    path.write_text(text)
    output = directory / case['file']
    result = subprocess.run([cli, '-o', str(output), str(path)], capture_output=True,
                            text=True, check=True, timeout=30)
    assert not result.stdout and not result.stderr, result
    generated = output.read_text()
    assert f'class {name} <' in generated, case
    snapshot = directory / f'{frontend}.cr'
    snapshot.write_text(generated)
    if frontend == 'logos':
        assert generated == (directory / 'default.cr').read_text(), case
print(json.dumps({'frontend': frontend, 'cases': len(cases)}))
