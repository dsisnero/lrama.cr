from pathlib import Path
import json,subprocess,sys

scratch=Path('temp/feature-flags/cli')
scratch.mkdir(parents=True,exist_ok=True)
for case in json.loads(Path('spec/fixtures/feature_flags/cli.json').read_text()):
    input_path=scratch/(case['name']+'.y')
    output_path=scratch/(case['name']+('.c' if sys.argv[1]=='source' else '.cr'))
    input_path.write_text(case['source'])
    output_path.unlink(missing_ok=True)
    command=[sys.argv[2],'lrama/exe/lrama'] if sys.argv[1]=='source' else [sys.argv[1]]
    result=subprocess.run(command+case['args']+['-o',str(output_path),str(input_path)],capture_output=True,text=True,timeout=30)
    assert result.returncode==case['status'],(case['name'],result.returncode,result.stderr)
    exists=output_path.exists()
    locations=None
    if exists:
        text=output_path.read_text()
        if sys.argv[1]=='source':
            assert 'yychar = yylex (&yylval' in text
            locations='yychar = yylex (&yylval, &yylloc);' in text
        else:
            assert 'HAS_LOCATIONS = ' in text
            locations='HAS_LOCATIONS = true' in text
    print(json.dumps([case['name'],result.returncode,result.stdout,result.stderr,exists,locations],separators=(',',':'),ensure_ascii=False))
