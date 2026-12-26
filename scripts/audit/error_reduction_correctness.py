"""Run maintained LAC/error-reduction contracts across generated parsers."""
import argparse
import difflib
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FIXTURES = ROOT / "spec/fixtures/error_reduction_correctness"
DEFAULT_SCRATCH = ROOT / "temp/generator-handoff"


def run_command(command, log):
    log = Path(log)
    log.parent.mkdir(parents=True, exist_ok=True)
    with log.open("w") as output:
        result = subprocess.run(command, cwd=ROOT, stdout=output, stderr=subprocess.STDOUT, check=False)
    if result.returncode:
        print(f"Command failed ({result.returncode}): {' '.join(map(str, command))}")
        print("\n".join(log.read_text(errors="replace").splitlines()[-22:]))
        print(f"Full log: {log.relative_to(ROOT) if log.is_relative_to(ROOT) else log}")
    return result.returncode


def configure_environment(scratch):
    scratch.mkdir(parents=True, exist_ok=True)
    os.environ.setdefault("TMPDIR", str(scratch))
    os.environ.setdefault("CRYSTAL_CACHE_DIR", str(ROOT / ".crystal-cache"))


def build_cli(work, frontend, log_dir):
    cli = work / f"cli-{frontend}"
    flags = ["-Duse_logos_lexer"] if frontend == "logos" else []
    if run_command(["crystal", "build", "--error-trace", *flags, "src/lrama/main.cr", "-o", str(cli)], log_dir / f"build-cli-{frontend}.log"):
        return None
    return cli


def render_source(fixture, extension, lr_type, work):
    runtime = os.path.relpath(ROOT / "src/lrama/runtime", work)
    text = (FIXTURES / fixture.format(extension=extension)).read_text()
    return text.replace("@LR_TYPE@", lr_type).replace("@RUNTIME@", runtime)


def build_and_run(work, driver_name, generated_flags, label, log_dir):
    executable = work / f"run-{label}"
    driver = work / driver_name
    if run_command(["crystal", "build", "--error-trace", *generated_flags, str(driver), "-o", str(executable)], log_dir / f"build-{label}.log"):
        return None
    actual = work / f"{label}.jsonl"
    if run_command([str(executable)], actual):
        return None
    return actual.read_text()


def compare_contract(label, expected, actual):
    if actual == expected:
        print(f"PASS {label}")
        return False
    print(f"FAIL {label}")
    print("".join(difflib.unified_diff(expected.splitlines(True), actual.splitlines(True), fromfile="required", tofile="actual")))
    return True


def run_seed_matrix(full, work, log_dir, clis):
    shutil.copyfile(FIXTURES / "driver.cr", work / "driver.cr")
    frontends = ["default", "logos"] if full else ["default"]
    backends = ["default", "logos"] if full else ["default"]
    modes = [("lalr", "none"), ("lalr", "full")]
    if full:
        modes += [("ielr", "none"), ("ielr", "full"), ("pslr", "full")]
    failures = 0
    checked = 0
    for frontend in frontends:
        cli = clis[frontend]
        for extension in ["y", "crg"]:
            for lr_type, lac in modes:
                for directive in [True, False]:
                    # Fast controls include directive-free LALR with LAC off.
                    # The full target checks all 80 supported configurations.
                    if not full and not directive and lac == "full":
                        continue
                    label = f"{extension}-{lr_type}-{lac}-{'with' if directive else 'without'}-{frontend}"
                    source = render_source("grammar.{extension}", extension, lr_type, work)
                    if not directive:
                        source = "\n".join(line for line in source.splitlines() if "on_error_reduce x" not in line) + "\n"
                    grammar = work / f"input.{extension}"
                    grammar.write_text(source)
                    if run_command([str(cli), "-e", f"--define=parse.lac={lac}", str(grammar), "-o", str(work / "parser.cr")], log_dir / f"generate-{label}.log"):
                        return None
                    expected = (FIXTURES / f"expected-{extension}-{'with' if directive else 'without'}.jsonl").read_text()
                    # Require LAC to stay enabled: copying the non-LAC semantic
                    # control is not permission to disable the implementation.
                    if lac == "full":
                        expected = expected.replace('["lac",false]', '["lac",true]')
                    for backend in backends:
                        case = f"{label}-{backend}"
                        generated_flags = ["-Duse_logos_generated_lexer"] if backend == "logos" else []
                        actual = build_and_run(work, "driver.cr", generated_flags, case, log_dir)
                        if actual is None:
                            return None
                        checked += 1
                        if compare_contract(case, expected, actual):
                            failures += 1
    print(f"C2 seed: {checked} generated configurations; {failures} contract failures")
    return failures


def run_full_interactions(work, log_dir, clis):
    cli = clis["default"]
    shutil.copyfile(FIXTURES / "extended_driver.cr", work / "extended_driver.cr")
    shutil.copyfile(FIXTURES / "repair_driver.cr", work / "repair_driver.cr")
    failures = 0
    checked = 0

    extended_expected = (FIXTURES / "expected-extended.jsonl").read_text()
    for extension in ["y", "crg"]:
        for lr_type, lac in [("lalr", "full"), ("pslr", "full")]:
            label = f"interaction-{extension}-{lr_type}-{lac}"
            grammar = work / f"input.{extension}"
            grammar.write_text(render_source("interaction.{extension}", extension, lr_type, work))
            if run_command([str(cli), "-e", f"--define=parse.lac={lac}", str(grammar), "-o", str(work / "parser.cr")], log_dir / f"generate-{label}.log"):
                return None
            for backend in ["default", "logos"]:
                case = f"{label}-{backend}"
                generated_flags = ["-Duse_logos_generated_lexer"] if backend == "logos" else []
                actual = build_and_run(work, "extended_driver.cr", generated_flags, case, log_dir)
                if actual is None:
                    return None
                checked += 1
                if compare_contract(case, extended_expected, actual):
                    failures += 1

    repair_expected = (FIXTURES / "expected-repair.jsonl").read_text()
    for extension in ["y", "crg"]:
        for lr_type, lac in [("lalr", "none"), ("lalr", "full"), ("pslr", "full")]:
            label = f"repair-{extension}-{lr_type}-{lac}"
            grammar = work / f"input.{extension}"
            grammar.write_text(render_source("repair.{extension}", extension, lr_type, work))
            if run_command([str(cli), "-e", f"--define=parse.lac={lac}", str(grammar), "-o", str(work / "parser.cr")], log_dir / f"generate-{label}.log"):
                return None
            for backend in ["default", "logos"]:
                case = f"{label}-{backend}"
                generated_flags = ["-Duse_logos_generated_lexer"] if backend == "logos" else []
                actual = build_and_run(work, "repair_driver.cr", generated_flags, case, log_dir)
                if actual is None:
                    return None
                checked += 1
                if compare_contract(case, repair_expected, actual):
                    failures += 1

    print(f"C2 interactions: {checked} generated configurations; {failures} contract failures")
    return failures


def run(full=False, scratch=None):
    work = Path(scratch).resolve() if scratch else (DEFAULT_SCRATCH / "c2").resolve()
    if work.exists():
        shutil.rmtree(work)
    configure_environment(work)
    log_dir = work / "logs"
    log_dir.mkdir(parents=True, exist_ok=True)
    clis = {}
    frontend_list = ["default", "logos"] if full else ["default"]
    for frontend in frontend_list:
        cli = build_cli(work, frontend, log_dir)
        if cli is None:
            return 2
        clis[frontend] = cli
    seed_failures = run_seed_matrix(full, work, log_dir, clis)
    if seed_failures is None:
        return 2
    interactions_failures = 0
    if full:
        interactions = run_full_interactions(work, log_dir, clis)
        if interactions is None:
            return 2
        interactions_failures = interactions
    if run_command(["crystal", "spec", "spec/pslr_lac_spec.cr"], log_dir / "pure-lac-control.log"):
        return 2
    print("C2: pure LAC controls pass.")
    return 1 if seed_failures or interactions_failures else 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--full", action="store_true", help="run the full seed matrix plus interaction and repair checks")
    args = parser.parse_args()
    return run(full=args.full)


if __name__ == "__main__":
    sys.exit(main())
