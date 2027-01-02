"""Execute new shared-closure and nonassoc/no-default witnesses with source C."""
import itertools,json,re,sys
from pathlib import Path
rows=[]
for case in json.loads(Path('spec/fixtures/vendor/context/cases.json').read_text()):
    if case['name'] not in ['shared-pure','nonassoc-error-shift']:continue
    for mode,unit in itertools.product(['lalr','ielr'],[False,True]):
        source=case['text'].replace('%%',f'%define lr.type {mode}\n%define lr.eliminate-unit-rules {str(unit).lower()}\n%%',1)
        chars=sorted(set(re.findall(r"'([^'\\])'",source)))
        token=lambda c:f'TOK_{ord(c)}'
        native=re.sub(r"'([^'\\])'",lambda m:token(m[1]),source)
        declarations='%token '+' '.join(map(token,chars))+'\n'
        lexing='%lexer {\n'+''.join(f' token {token(c)} /{re.escape(c)}/\n' for c in chars)+'}\n'
        native=declarations+native.replace('%%',lexing+'%%',1)
        inputs=[i[0] for i in case['inputs']];inputs+=inputs[:1]
        source_statuses=[0 if accepted else 1 for _,accepted in case['inputs']];source_statuses+=source_statuses[:1]
        boundaries={b['input']:b for b in case.get('native_recovery_boundary',[])}
        assert all(boundaries[i]['source']==status and boundaries[i]['native']!=status for i,status in zip(inputs,source_statuses) if i in boundaries)
        native_statuses=[boundaries[i]['native'] if i in boundaries else status for i,status in zip(inputs,source_statuses)]
        rows.append(dict(name=f"{case['name']}/{mode}/unit={unit}",source=source,native=native,named=False,shuffled=False,recovery=True,inputs=inputs,source_statuses=source_statuses,native_statuses=native_statuses,boundaries=list(boundaries.values())))
assert len(rows)==8
assert sum(len(r['inputs']) for r in rows)==44
assert sum(s!=n for r in rows for s,n in zip(r['source_statuses'],r['native_statuses']))==4
Path(sys.argv[1]).write_text(json.dumps(rows,indent=2)+'\n')
for name in ['source','native']:
    Path(sys.argv[1]+'.'+name).write_text(''.join(str(status)+'\n' for row in rows for status in row[name+'_statuses']))
