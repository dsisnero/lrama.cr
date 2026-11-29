"""Compare constructor acceptance with the pinned Ruby class (no network).

Ruby rejects invalid calls at runtime; Crystal rejects them during compilation.
Use RUBY to select the Ruby executable. Scratch sources/logs stay under temp/.
"""

import os
from pathlib import Path
import subprocess


ROOT = Path(__file__).resolve().parents[2]
SCRATCH = ROOT / "temp/precedence-contracts"
SCRATCH.mkdir(parents=True, exist_ok=True)
FIELDS = {"type": ":left", "symbol": "nil", "precedence": "0", "lineno": "0"}
CASES = {"complete": (FIELDS, True), "explicit_nil": ({k: "nil" for k in FIELDS}, True)}
for field in FIELDS:
    CASES[f"missing_{field}"] = ({k: v for k, v in FIELDS.items() if k != field}, False)
CASES.update({"empty": ({}, False), "rank_only": ({"precedence": "1"}, False),
              "retired_text": ({**FIELDS, "s_value": '"PLUS"'}, False)})


def check(name, arguments, expected):
    call = f"Lrama::Grammar::Precedence.new({arguments})"
    ruby = subprocess.run(
        [os.environ.get("RUBY", "ruby"), "-r", str(ROOT / "lrama/lib/lrama/grammar/precedence.rb"),
         "-e", f"begin; {call}; puts 'accepted'; rescue ArgumentError; puts 'rejected'; end"],
        capture_output=True, text=True, check=True,
    )
    source = SCRATCH / f"{name}.cr"
    source.write_text(f'require "../../src/lrama"\n{call}\n')
    crystal = subprocess.run(
        ["crystal", "build", "--no-codegen", str(source)], cwd=ROOT,
        env={**os.environ, "CRYSTAL_CACHE_DIR": str(ROOT / ".crystal-cache")},
        capture_output=True, text=True,
    )
    (SCRATCH / f"{name}.log").write_text(crystal.stdout + crystal.stderr)
    ruby_accepts = ruby.stdout.strip() == "accepted"
    crystal_accepts = crystal.returncode == 0
    # Reject crashes/unrelated failures as evidence of a constructor rejection.
    diagnostic = crystal.stdout + crystal.stderr
    if not crystal_accepts and not any(message in diagnostic for message in (
        "missing argument", "no overload matches", "wrong number of arguments", "no parameter named"
    )):
        raise RuntimeError(f"{name}: unexpected compiler failure; see {source.with_suffix('.log')}")
    print(f"{name}: Ruby={'accept' if ruby_accepts else 'ArgumentError'}, "
          f"Crystal={'accept' if crystal_accepts else 'compile rejection'}", flush=True)
    if ruby_accepts != expected or crystal_accepts != expected:
        raise AssertionError(f"{name}: expected acceptance={expected}; see {source.with_suffix('.log')}")


for case_name, (fields, accepted) in CASES.items():
    check(case_name, ", ".join(f"{key}: {value}" for key, value in fields.items()), accepted)
check("old_positional", 'nil, "PLUS", :left, 1, 1', False)

# Compare actual metadata, comparison, usage, duplicate and warning behavior.
outputs = []
for language, command in (
    ("ruby", [os.environ.get("RUBY", "ruby"), "scripts/audit/declaration_contracts.rb"]),
    ("crystal", ["crystal", "run", "scripts/audit/declaration_contracts.cr"]),
):
    result = subprocess.run(command, cwd=ROOT, capture_output=True, text=True, check=True,
                            env={**os.environ, "CRYSTAL_CACHE_DIR": str(ROOT / ".crystal-cache")})
    (SCRATCH / f"declaration-{language}.txt").write_text(result.stdout)
    outputs.append([line for line in result.stdout.splitlines() if line.startswith("precedence.")])
if not outputs[0] or outputs[0] != outputs[1]:
    raise AssertionError("Precedence runtime probes differ; inspect temp/precedence-contracts/declaration-*.txt")
print(f"Runtime Precedence probe: {len(outputs[0])} matching observations", flush=True)
