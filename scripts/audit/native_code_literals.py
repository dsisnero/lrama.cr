"""Compile and execute maintained native Crystal literal contracts sequentially."""
from pathlib import Path
import shutil
import sys

from error_reduction_correctness import build_cli, configure_environment, run_command

ROOT = Path(__file__).resolve().parents[2]
FIXTURES = ROOT / "spec/fixtures/native_code_literals"
WORK = ROOT / "temp/native-code-literals"


def main():
    configure_environment(WORK)
    logs = WORK / "logs"
    checked = 0
    for frontend in ["default", "logos"]:
        cli = build_cli(WORK, frontend, logs)
        if cli is None:
            return 1
        for locations in [False, True]:
            label = f"{frontend}-{'locations' if locations else 'plain'}"
            work = WORK / label
            work.mkdir(parents=True, exist_ok=True)
            source = (FIXTURES / "grammar.crg").read_text()
            source = source.replace("@LOCATIONS@", "locations" if locations else "")
            location_check = '%Q(#{@x.try(&.first_line)} #{@span.try(&.first_line)}) == "1 1" && /#{@1.try(&.first_line)}/.matches?("1")' if locations else "true"
            source = source.replace("@LOCATION_CHECK@", location_check)
            grammar = work / "grammar.crg"
            grammar.write_text(source)
            generated = work / "parser.cr"
            if run_command([str(cli), str(grammar), "-o", str(generated)], logs / f"generate-{label}.log"):
                return 1
            text = generated.read_text()
            for literal in ["/@x/", "/[@$1x]+/i", r"/\/@x\//", "%q(@x $1)", "/@x$1/", "%q(@x$1)"]:
                if literal not in text:
                    raise AssertionError(f"missing literal {literal!r} in {label}")
            shutil.copyfile(FIXTURES / "driver.cr", work / "driver.cr")
            for backend in ["default", "logos"]:
                case = f"{label}-{backend}"
                flags = ["-Duse_logos_generated_lexer"] if backend == "logos" else []
                executable = work / f"run-{backend}"
                if run_command(["crystal", "build", *flags, str(work / "driver.cr"), "-o", str(executable)], logs / f"build-{case}.log"):
                    return 1
                if run_command([str(executable)], logs / f"run-{case}.log"):
                    return 1
                checked += 1
                print(f"PASS {case}", flush=True)
    print(f"C4: {checked} generated configurations; 37 Boolean contracts each, including a negative control")
    return 0


if __name__ == "__main__":
    sys.exit(main())
