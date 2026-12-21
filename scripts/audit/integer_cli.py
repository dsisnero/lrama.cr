from pathlib import Path
import json,subprocess,sys

scratch=Path('temp/integer-tokens/cli')
scratch.mkdir(parents=True,exist_ok=True)
for case in json.loads(Path('spec/fixtures/integer_tokens/cli.json').read_text()):
    input_path=scratch/(case['name']+'.y')
    output_path=scratch/(case['name']+('.c' if sys.argv[1]=='source' else '.cr'))
    input_path.write_text(case['source'])
    output_path.unlink(missing_ok=True)
    command=[sys.argv[2],'lrama/exe/lrama'] if sys.argv[1]=='source' else [sys.argv[1]]
    result=subprocess.run(command+['-o',str(output_path),str(input_path)],capture_output=True,text=True,timeout=30)
    assert result.returncode==case['status'],(case['name'],result.returncode,result.stderr)
    exists=output_path.exists()
    nonempty=exists and output_path.stat().st_size>0
    assert nonempty==(case['status']==0),(case['name'],exists,nonempty)
    print(json.dumps([case['name'],result.returncode,result.stdout,result.stderr,exists,nonempty],separators=(',',':'),ensure_ascii=False))
