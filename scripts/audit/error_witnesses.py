"""Replay every CLI error witness in generated parsers; sequential builds only."""
import json
import os
from pathlib import Path
import re
import shutil
import sys

from error_reduction_correctness import build_cli, configure_environment, run_command

ROOT = Path(__file__).resolve().parents[2]
FIXTURES = ROOT / "spec/fixtures/error_witnesses"
WORK = ROOT / "temp/error-witnesses"


def read_report(path, lac):
    text = path.read_text()
    if "search: complete; inputs shortest" not in text:
        raise ValueError(f"finite fixture must exhaust its configuration search: {path}")
    if f"LAC: {'enabled' if lac else 'disabled'}" not in text:
        raise ValueError("wrong declared report model")
    text = text.split("Reachable Error States\n", 1)[1].split("\nGrammar\n", 1)[0]
    entries = []
    for state, body in re.findall(r"^State (\d+)\n(.*?)(?=^State |\Z)", text, re.M | re.S):
        def tokens(label):
            value = re.search(rf"^    {label}: (.*)$", body, re.M).group(1)
            return [] if value == "(none)" else value.split(", ")
        inputs = []
        for value in re.findall(r"^    input: (.*)$", body, re.M):
            names = re.findall(r"end of file|[A-Z]+", value)
            if " ".join(names) != value:
                raise ValueError(f"unparsed witness {value!r}")
            inputs.append(names)
        entries.append({"state": int(state), "expected": tokens("expected"),
                        "unexpected": tokens("unexpected"), "inputs": inputs})
    if not entries or not any(["B", "B", "X", "end of file"] in entry["inputs"] for entry in entries):
        raise ValueError("missing longer reachable witness")
    return {"lac": lac, "entries": entries}


def main():
    configure_environment(WORK)
    logs = WORK / "logs"
    checked = 0
    witnesses = 0
    for frontend in ["default", "logos"]:
        cli = build_cli(WORK, frontend, logs)
        if cli is None:
            return 1
        for extension in ["y", "crg"]:
            for lr, lac in [("lalr", False), ("lalr", True), ("ielr", False), ("ielr", True), ("pslr", True)]:
                # Exercise both plain conflict resolution and intentional fallback
                # provenance in every frontend/format, with and without LAC.
                for fallback in [False, True]:
                    label = f"{frontend}-{extension}-{lr}-{'full' if lac else 'none'}-{'fallback' if fallback else 'plain'}"
                    work = WORK / label
                    work.mkdir(parents=True, exist_ok=True)
                    runtime = os.path.relpath(ROOT / "src/lrama/runtime", work)
                    source = (FIXTURES / f"grammar.{extension}").read_text()
                    directive = ("%on_error_reduce b" if extension == "y" else "on_error_reduce b") if fallback else ""
                    source = source.replace("@LR_TYPE@", lr).replace("@RUNTIME@", runtime).replace("@ON_ERROR@", directive)
                    grammar = work / f"grammar.{extension}"
                    grammar.write_text(source)
                    report = work / "errors.output"
                    alias = "list-errors" if fallback else "errors"
                    command = [str(cli), f"--report={alias}", f"--report-file={report}",
                               f"--define=parse.lac={'full' if lac else 'none'}", str(grammar), "-o", str(work / "parser.cr")]
                    if run_command(command, logs / f"generate-{label}.log"):
                        return 1
                    manifest = read_report(report, lac)
                    manifest_path = work / "witnesses.json"
                    manifest_path.write_text(json.dumps(manifest))
                    witnesses += sum(len(entry["inputs"]) for entry in manifest["entries"])
                    shutil.copyfile(FIXTURES / "driver.cr", work / "driver.cr")
                    executable = work / "run"
                    if run_command(["crystal", "build", str(work / "driver.cr"), "-o", str(executable)], logs / f"build-{label}.log"):
                        return 1
                    if run_command([str(executable), str(manifest_path)], logs / f"run-{label}.log"):
                        return 1
                    checked += 1
                    print(f"PASS {label}", flush=True)
    print(f"C3: {checked} generated configurations; {witnesses} witnesses replayed; {2 * checked} acceptance controls")
    return 0


if __name__ == "__main__":
    sys.exit(main())
