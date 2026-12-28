"""Capture full actual CLI failures and parser-output preservation."""
import json
from pathlib import Path
import subprocess
import sys

scratch = Path("temp/command-io-contracts")
scratch.mkdir(parents=True, exist_ok=True)
input_file = scratch / "invalid.y"
output_file = scratch / "preserved.out"
command = [sys.argv[1], "lrama/exe/lrama"] if sys.argv[1] == "ruby" else [sys.argv[1]]
for failure in ("grammar", "render"):
    text = "%%\nstart A;\n" if failure == "grammar" else "%token A\n%%\nstart: A;\n"
    input_file.write_text(text)
    for mode in ("file", "stdin"):
        output_file.write_text("existing output\n")
        args = command + ["-o", str(output_file)]
        if failure == "render":
            args += ["-S", "not-a-template"]
        args += [str(input_file)] if mode == "file" else ["-", "virtual.y"]
        result = subprocess.run(args, input=text if mode == "stdin" else None,
                                capture_output=True, text=True, check=False, timeout=30)
        assert result.returncode == 1
        assert output_file.read_text() == "existing output\n"
        stderr = result.stderr.replace(str(Path.cwd()), "{root}")
        print(json.dumps([failure, mode, result.returncode, result.stdout, stderr,
                          output_file.read_text()], ensure_ascii=False))
