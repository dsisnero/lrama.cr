"""Run maintained C2-C5 contracts; failures remain failures."""
import argparse
import os
import re
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
SCRATCH = ROOT / "temp/generator-handoff"
SPECS = ROOT / "spec/deferred/generator_correctness"
sys.path.insert(0, str(Path(__file__).resolve().parent))
from error_reduction_correctness import run as run_error_reduction


def run(command, log):
    with log.open("w") as output:
        result = subprocess.run(command, cwd=ROOT, stdout=output, stderr=subprocess.STDOUT, check=False)
    if result.returncode:
        print(f"Command failed ({result.returncode}): {' '.join(map(str, command))}")
        print("\n".join(log.read_text(errors="replace").splitlines()[-22:]))
        print(f"Full log: {log.relative_to(ROOT)}")
    return result.returncode


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("phase", choices=["c2", "c3", "c4", "c5", "all"])
    parser.add_argument("--full", action="store_true", help="C2 complete frontend/backend/LR/directive matrix")
    args = parser.parse_args()
    SCRATCH.mkdir(parents=True, exist_ok=True)
    os.environ.setdefault("TMPDIR", str(SCRATCH))
    os.environ.setdefault("CRYSTAL_CACHE_DIR", str(ROOT / ".crystal-cache"))
    phases = ["c2", "c3", "c4", "c5"] if args.phase == "all" else [args.phase]
    outcomes = {}
    for phase in phases:
        if phase == "c2":
            status = run_error_reduction(args.full, SCRATCH / "c2")
        else:
            filename = {"c3": "c3_error_witnesses.cr", "c4": "c4_regex_literals.cr", "c5": "c5_nullable_patterns.cr"}[phase]
            log = SCRATCH / f"{phase}.log"
            spec = {"c3": ROOT / "spec/error_witnesses_spec.cr", "c4": ROOT / "spec/native_code_literals_spec.cr", "c5": ROOT / "spec/pslr_nullable_patterns_spec.cr"}.get(phase, SPECS / filename)
            status = run(["crystal", "spec", str(spec)], log)
            counts = re.findall(r"(\d+) examples", log.read_text(errors="replace"))
            minimum = {"c3": 3, "c4": 3, "c5": 6}[phase]
            if not counts or int(counts[-1]) < minimum:
                print(f"Missing contracts: {phase} must execute at least {minimum} examples.")
                status = 2
        outcomes[phase] = status
        print(f"{phase.upper()}: {'PASS seed' if status == 0 else 'FAIL — inspect contract/tool log'} (exit {status})", flush=True)
    print("C2-C5 contract seeds are maintained in normal gates. Seed success alone is not phase acceptance.")
    return 2 if 2 in outcomes.values() else (1 if any(outcomes.values()) else 0)


if __name__ == "__main__":
    sys.exit(main())
