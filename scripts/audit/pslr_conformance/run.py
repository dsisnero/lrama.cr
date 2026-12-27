"""Qualify the native generator against the exact C5 oracle, with LAC enabled."""
import argparse
import os
from pathlib import Path
import re
import subprocess

from regressions import execute, check_frontend

ROOT = Path(__file__).resolve().parents[3]
HERE = Path(__file__).resolve().parent
PIN = "5155ce7aecf3b7e16d91e79e7e4f81cb8382439c"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--oracle", type=Path, default=Path(os.environ.get("PSLR_ORACLE", ROOT / "temp/c5-oracle")))
    parser.add_argument("--frontend", choices=["default", "logos"], default="default")
    parser.add_argument("--random", type=int, default=200)
    parser.add_argument("--patterns", type=int, default=50)
    parser.add_argument("--seed", type=int, default=0)
    args = parser.parse_args()
    oracle = args.oracle.resolve()
    revision = subprocess.check_output(["git", "-C", str(oracle), "rev-parse", "HEAD"], text=True).strip()
    assert revision == PIN, f"Oracle must be pinned at {PIN}; found {revision}"
    for command in [["git", "-C", str(oracle), "diff", "--exit-code"],
                    ["git", "-C", str(oracle), "diff", "--cached", "--exit-code"]]:
        subprocess.run(command, check=True, stdout=subprocess.DEVNULL)
    work = ROOT / f"temp/pslr-conformance-{args.frontend}-{args.seed}"
    work.mkdir(parents=True, exist_ok=True)
    (work / "tmp").mkdir(exist_ok=True)
    os.environ.setdefault("TMPDIR", str(work / "tmp"))
    os.environ.setdefault("CRYSTAL_CACHE_DIR", str(ROOT / ".crystal-cache"))
    oracle_cli = oracle / "spec/pslr-conformance/bin/pslr-conformance"
    execute(["ruby", str(oracle_cli), "selftest"], work / "selftest.log")
    print(f"PASS oracle selftest at {PIN}", flush=True)
    native = work / "native"
    command = ["crystal", "build", str(HERE / "native.cr"), "-o", str(native)]
    if args.frontend == "logos":
        command.append("-Duse_logos_lexer")
    execute(command, work / "build.log")
    check_frontend(native, args.frontend, work / "frontend.log")
    os.environ["C5_NATIVE"] = str(native)
    report = work / "report.md"
    command = ["ruby", str(oracle_cli), "check", f"--command=ruby {HERE / 'adapter.rb'}",
               f"--random={args.random}", f"--patterns={args.patterns}", f"--seed={args.seed}",
               f"--keep={work / 'generated'}", f"--report={report}"]
    print(f"Checking 68 fixed + {args.random} random + {args.patterns} pattern grammars ({args.frontend}, seed {args.seed})", flush=True)
    execute(command, work / "check.log")
    text = report.read_text()
    results = re.findall(r"^\| ([A-Z]+-\d+) \| (\w+) \|", text, re.M)
    assert len(results) == 61 and all(status == "pass" for _, status in results), results
    assert "## Differences" not in text, "Differences outside the requirement summary remain failures"
    extras = sorted(path for path in (ROOT / "spec/fixtures/pslr_conformance").glob("*.y") if not path.name.startswith("._"))
    command = ["ruby", str(oracle_cli), "check", f"--command=ruby {HERE / 'adapter.rb'}",
               "--random=0", "--patterns=0", f"--keep={work / 'regressions'}", *map(str, extras)]
    execute(command, work / "regressions.log")
    print((work / "check.log").read_text(), end="")
    print(f"PASS {len(extras)} additional maintained grammars")
    print(f"PASS all 61 requirements; complete evidence: {work.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
