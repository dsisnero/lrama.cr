"""Generate all explicit naming cases through the real CLI and build consumer batches."""
import json
from pathlib import Path
import subprocess
import sys

cli, frontend = sys.argv[1:]
scratch = Path("temp/command-class-names")
scratch.mkdir(parents=True, exist_ok=True)
cases = json.loads(Path("spec/fixtures/command_class_names/cases.json").read_text())
template = Path("spec/fixtures/semantic_values/ast.y").read_text()
batches = [[], []]
expected = [[], []]
seen = set()
for index, case in enumerate(cases):
    classname = case["class"]
    # Duplicate Parser controls need a separate compilation unit.
    batch = int(classname in seen)
    seen.add(classname)
    node = f"NamingNode{index}"
    grammar = template.replace("AstNode", node).replace("Ast.new", classname + ".new")
    grammar = grammar.replace("AstLexer.new", classname + "Lexer.new")
    grammar = grammar.replace('puts "status=#{status}"', f'puts "{case["file"]}:status=#{{status}}"')
    input_path = scratch / "input.y"
    input_path.write_text(grammar)
    output_path = scratch / case["file"]
    result = subprocess.run([cli, "-o", str(output_path), str(input_path)],
                            capture_output=True, text=True, check=True, timeout=30)
    assert not result.stdout and not result.stderr, result
    output = output_path.read_text()
    assert f"class {classname} <" in output, case
    batches[batch].append(output)
    expected[batch] += ["(add 12 30)", f'{case["file"]}:status=0']
for index, (programs, lines) in enumerate(zip(batches, expected)):
    (scratch / f"{frontend}-{index}.cr").write_text("\n".join(programs))
    (scratch / f"{frontend}-{index}.expected").write_text("\n".join(lines) + "\n")
print(json.dumps({"frontend": frontend, "reserved": sum(c["reserved"] for c in cases),
                  "controls": sum(not c["reserved"] for c in cases), "batches": len(batches)}))
