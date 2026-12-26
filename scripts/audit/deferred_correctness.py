"""Run real opt-in correctness contracts. Failures stay failures; no xfail/skip mode."""
import argparse
import difflib
import os
import re
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
SCRATCH = ROOT / "temp/generator-handoff"
FIXTURES = ROOT / "spec/fixtures/deferred_correctness/c2"
SPECS = ROOT / "spec/deferred/generator_correctness"


def run(command, log):
    with log.open("w") as output:
        result = subprocess.run(command, cwd=ROOT, stdout=output, stderr=subprocess.STDOUT, check=False)
    if result.returncode:
        print(f"Command failed ({result.returncode}): {' '.join(map(str, command))}")
        print("\n".join(log.read_text(errors="replace").splitlines()[-22:]))
        print(f"Full log: {log.relative_to(ROOT)}")
    return result.returncode


def c2(full):
    work = SCRATCH / "c2"
    work.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(FIXTURES / "driver.cr", work / "driver.cr")
    frontends = ["default", "logos"] if full else ["default"]
    backends = ["default", "logos"] if full else ["default"]
    modes = [("lalr", "none"), ("lalr", "full")]
    if full:
        modes += [("ielr", "none"), ("ielr", "full"), ("pslr", "full")]
    failures = 0
    checked = 0
    for frontend in frontends:
        cli = work / f"cli-{frontend}"
        flags = ["-Duse_logos_lexer"] if frontend == "logos" else []
        if run(["crystal", "build", "--error-trace", *flags, "src/lrama/main.cr", "-o", str(cli)], work / f"build-cli-{frontend}.log"):
            return 2
        for extension in ["y", "crg"]:
            for lr_type, lac in modes:
                for directive in [True, False]:
                    # Fast controls include directive-free LALR with LAC off.
                    # The full target checks all 80 supported configurations.
                    if not full and not directive and lac == "full":
                        continue
                    label = f"{extension}-{lr_type}-{lac}-{'with' if directive else 'without'}-{frontend}"
                    source = (FIXTURES / f"grammar.{extension}").read_text()
                    source = source.replace("@LR_TYPE@", lr_type).replace("@RUNTIME@", os.path.relpath(ROOT / "src/lrama/runtime", work))
                    if not directive:
                        source = "\n".join(line for line in source.splitlines() if "on_error_reduce x" not in line) + "\n"
                    grammar = work / f"input.{extension}"
                    grammar.write_text(source)
                    if run([str(cli), "-e", f"--define=parse.lac={lac}", str(grammar), "-o", str(work / "parser.cr")], work / f"generate-{label}.log"):
                        return 2
                    expected = (FIXTURES / f"expected-{extension}-{'with' if directive else 'without'}.jsonl").read_text()
                    # Require LAC to stay enabled: copying the non-LAC semantic
                    # control is not permission to disable the implementation.
                    if lac == "full":
                        expected = expected.replace('["lac",false]', '["lac",true]')
                    for backend in backends:
                        case = f"{label}-{backend}"
                        executable = work / f"run-{case}"
                        generated_flags = ["-Duse_logos_generated_lexer"] if backend == "logos" else []
                        if run(["crystal", "build", "--error-trace", *generated_flags, str(work / "driver.cr"), "-o", str(executable)], work / f"build-{case}.log"):
                            return 2
                        actual_path = work / f"{case}.jsonl"
                        if run([str(executable)], actual_path):
                            return 2
                        actual = actual_path.read_text()
                        checked += 1
                        if actual != expected:
                            failures += 1
                            print(f"FAIL {case}")
                            print("".join(difflib.unified_diff(expected.splitlines(True), actual.splitlines(True), fromfile="required", tofile="actual")))
                        else:
                            print(f"PASS {case}")
    # This protects real LAC semantics against a fix that keeps only its flag on.
    if run(["crystal", "spec", "spec/pslr_lac_spec.cr"], work / "pure-lac-control.log"):
        return 2
    print(f"C2: {checked} generated configurations; {failures} contract failures; pure LAC controls pass.")
    print("These are seed contracts. Complete the C2 handoff exit checklist before closing the phase.")
    return 1 if failures else 0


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
            status = c2(args.full)
        else:
            filename = {"c3": "c3_error_witnesses.cr", "c4": "c4_regex_literals.cr", "c5": "c5_nullable_patterns.cr"}[phase]
            log = SCRATCH / f"{phase}.log"
            status = run(["crystal", "spec", str(SPECS / filename)], log)
            counts = re.findall(r"(\d+) examples", log.read_text(errors="replace"))
            minimum = {"c3": 3, "c4": 3, "c5": 6}[phase]
            if not counts or int(counts[-1]) < minimum:
                print(f"Missing contracts: {phase} must execute at least {minimum} examples.")
                status = 2
        outcomes[phase] = status
        print(f"{phase.upper()}: {'PASS seed' if status == 0 else 'FAIL — inspect contract/tool log'} (exit {status})", flush=True)
    print("No production fixes are included here. Seed success is not full correctness acceptance.")
    return 2 if 2 in outcomes.values() else (1 if any(outcomes.values()) else 0)


if __name__ == "__main__":
    sys.exit(main())
