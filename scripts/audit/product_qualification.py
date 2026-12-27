"""C6 executable compatibility matrix. Compile sequentially; never count exclusions as passes."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import time

from error_reduction_correctness import FIXTURES, render_source

ROOT = Path(__file__).resolve().parents[2]
PIN = "c4155c40cca72ae039ac2c4a948103455e744b2f"
MODES = [("lalr", "none"), ("lalr", "full"), ("ielr", "none"), ("ielr", "full"), ("pslr", "full")]


def describe_axes(row):
    """Source-derived fixture labels; these are not additional executed cells."""
    workload = row.get("workload", "ordinary")
    language = row["language"]
    features = {
        "ordinary": dict(recovery="per maintained scenario", semantic_values="primitive generic channel", parameters="common/parse/lex per scenario", hooks="per maintained scenario", lexer_states=["INITIAL"], source="spec/fixtures/runtime_execution/cases.json"),
        "interaction": dict(recovery=True, semantic_values="C2Value class / String / Bool", parameters=["common", "parse", "lex"], hooks=["shift", "before_reduce", "after_reduce", "error_shift", "pop"], lexer_states=["INITIAL"], source=f"spec/fixtures/error_reduction_correctness/interaction.{language}", error_reductions=True, predicates=True, repair_declaration=True),
        "repair": dict(recovery=True, semantic_values="String", parameters=[], hooks=[], lexer_states=["INITIAL"], source=f"spec/fixtures/error_reduction_correctness/repair.{language}", repairs=True),
        "primitives": dict(recovery=False, semantic_values="Int32 / Float64 / String / Bytes / C6Value struct", parameters=[], hooks=[], lexer_states=["INITIAL"], source=f"spec/fixtures/product_qualification/primitives.{language}", unicode_byte_spans=True),
        "state": dict(recovery=True, semantic_values="C6State struct / String", parameters=["parse"], hooks=["shift", "error_shift"], lexer_states=["INITIAL", "STRING"], source=f"spec/fixtures/product_qualification/state.{language}"),
        "configuration": dict(recovery="not executed", semantic_values="not executed", parameters=[], hooks=[], lexer_states="not executed", source=f"spec/fixtures/product_qualification/primitives.{language}"),
    }
    return features[workload]


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


class Qualification:
    def __init__(self, work):
        self.work = work
        work.mkdir(parents=True, exist_ok=True)
        self.rows = []
        for marker in ["complete.json", "incomplete.json"]:
            (work / marker).unlink(missing_ok=True)
        os.environ.setdefault("TMPDIR", str(ROOT / "temp/c6-tmp"))
        os.environ.setdefault("CRYSTAL_CACHE_DIR", str(ROOT / ".crystal-cache"))
        Path(os.environ["TMPDIR"]).mkdir(parents=True, exist_ok=True)

    def command(self, command, label, cwd=ROOT, expected_error=None):
        log = self.work / f"{label}.log"
        started = time.monotonic()
        with log.open("w") as output:
            result = subprocess.run(list(map(str, command)), cwd=cwd, stdout=output, stderr=subprocess.STDOUT)
        text = log.read_text(errors="replace")
        if expected_error is None:
            assert result.returncode == 0, f"{label}: exit {result.returncode}: {text[-2500:]}"
        else:
            assert result.returncode != 0 and expected_error in text, f"{label}: required explicit rejection absent: {text[-2500:]}"
        return text, time.monotonic() - started

    def record(self, **row):
        row["axes"] = describe_axes(row)
        # Logos' unprofiled lexer remains an ordinary compatibility control.
        # A successful simple PSLR parse cannot certify profile-aware scanning.
        if row.get("lr") == "pslr" and row.get("backend") == "logos" and row["status"] == "pass":
            row["status"] = "fallback_control"
            row["boundary"] = "unprofiled Logos compatibility control; not general PSLR equivalence"
        self.rows.append(row)
        (self.work / "matrix.json").write_text(json.dumps(self.rows, indent=2) + "\n")
        print(f"{row['status'].upper()} {row['case']}", flush=True)

    def ordinary(self, baseline):
        head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=baseline, text=True).strip()
        assert head == PIN, (head, PIN)
        assert not subprocess.check_output(["git", "diff", "--name-only", "HEAD", "--", "src"], cwd=baseline)
        cases = ROOT / "spec/fixtures/runtime_execution/cases.json"
        assert digest(cases) == digest(baseline / "spec/fixtures/runtime_execution/cases.json")
        expected = (ROOT / "spec/fixtures/runtime_execution/program.expected").read_text()
        generator = (ROOT / "scripts/audit/product_runtime.cr").read_text()
        for version, checkout in [("main", baseline), ("current", ROOT)]:
            scratch = checkout / "temp/c6-ordinary"
            scratch.mkdir(parents=True, exist_ok=True)
            # Require exactly this checkout's implementation, not an installed lrama.
            (scratch / "generator.cr").write_text(generator)
            for frontend in ["default", "logos"]:
                frontend_flags = ["-Duse_logos_lexer"] if frontend == "logos" else []
                # Pinned main predates LAC. Its ordinary controls run with LAC
                # absent; current full-LAC behavior is compared to those traces.
                modes = [mode for mode in MODES[:4] if version != "main" or mode[1] == "none"]
                for lr, lac in modes:
                    label = f"ordinary-{version}-{frontend}-{lr}-{lac}"
                    baseline_flag = ["--baseline"] if version == "main" else []
                    self.command(["crystal", "run", *frontend_flags, scratch / "generator.cr", "--", cases, scratch / "program.cr", lr, lac, *baseline_flag], label + "-generate", checkout)
                    for backend in ["default", "logos"]:
                        flags = ["-Duse_logos_generated_lexer"] if backend == "logos" else []
                        case = label + "-" + backend
                        binary = scratch / "program"
                        self.command(["crystal", "build", *flags, scratch / "program.cr", "-o", binary], case + "-build", checkout)
                        actual, _ = self.command([binary, backend], case + "-run", checkout)
                        assert actual == expected, f"{case}: ordinary trace differs; see {self.work}"
                        self.record(case=case, status="pass", version=version, baseline_pin=PIN, language="y", frontend=frontend, backend=backend, lr=lr, lac=lac, scenarios=15, parses=24, trace_sha256=hashlib.sha256(actual.encode()).hexdigest())

    def interactions(self):
        scratch = ROOT / "temp/c6-interactions"
        scratch.mkdir(parents=True, exist_ok=True)
        identity = '''actual_backend = {% if flag?(:use_logos_generated_lexer) %} "logos" {% else %} "default" {% end %}
raise "Wrong generated backend" unless ARGV.shift? == actual_backend
'''
        for frontend in ["default", "logos"]:
            flags = ["-Duse_logos_lexer"] if frontend == "logos" else []
            cli = scratch / f"cli-{frontend}"
            self.command(["crystal", "build", *flags, "src/lrama/main.cr", "-o", cli], f"interaction-cli-{frontend}")
            for language in ["y", "crg"]:
                for lr, lac in MODES:
                    for fixture, driver, expected_name in [("interaction", "extended_driver", "expected-extended"), ("repair", "repair_driver", "expected-repair")]:
                        label = f"{fixture}-{language}-{frontend}-{lr}-{lac}"
                        grammar = scratch / f"input.{language}"
                        grammar.write_text(render_source(f"{fixture}.{{extension}}", language, lr, scratch))
                        lac_guard = f'raise "Wrong LAC mode" unless Parser::LAC_ENABLED == {str(lac == "full").lower()}\n'
                        (scratch / "driver.cr").write_text(identity + lac_guard + (FIXTURES / f"{driver}.cr").read_text())
                        self.command([cli, "-e", f"--define=parse.lac={lac}", grammar, "-o", scratch / "parser.cr"], label + "-generate")
                        expected = (FIXTURES / f"{expected_name}.jsonl").read_text()
                        if fixture == "interaction" and lac == "none":
                            expected = (ROOT / "spec/fixtures/product_qualification/expected-extended-none.jsonl").read_text()
                        for backend in ["default", "logos"]:
                            flags = ["-Duse_logos_generated_lexer"] if backend == "logos" else []
                            case = label + "-" + backend
                            binary = scratch / "program"
                            self.command(["crystal", "build", *flags, scratch / "driver.cr", "-o", binary], case + "-build")
                            actual, _ = self.command([binary, backend], case + "-run")
                            assert actual == expected, f"{case}: maintained interaction trace differs; see {self.work}"
                            self.record(case=case, status="pass", language=language, frontend=frontend, backend=backend, lr=lr, lac=lac, workload=fixture, trace_sha256=hashlib.sha256(actual.encode()).hexdigest())

    def boundaries(self, smoke=False):
        fixtures = ROOT / "spec/fixtures/product_qualification"
        scratch = ROOT / "temp/c6-boundaries"
        scratch.mkdir(parents=True, exist_ok=True)
        (ROOT / "temp/c6-interactions").mkdir(parents=True, exist_ok=True)
        for frontend in (["default"] if smoke else ["default", "logos"]):
            cli = ROOT / "temp/c6-interactions" / f"cli-{frontend}"
            flags = ["-Duse_logos_lexer"] if frontend == "logos" else []
            self.command(["crystal", "build", *flags, "src/lrama/main.cr", "-o", cli], f"boundary-cli-{frontend}")
            for language in ["y", "crg"]:
                grammar = scratch / f"input.{language}"
                runtime = os.path.relpath(ROOT / "src/lrama/runtime", scratch)
                source = (fixtures / f"primitives.{language}").read_text().replace("@RUNTIME@", runtime).replace("@LR_TYPE@", "pslr")
                grammar.write_text(source)
                label = f"unsupported-pslr-none-{language}-{frontend}"
                self.command([cli, "--define=parse.lac=none", grammar, "-o", scratch / "parser.cr"], label, expected_error="PSLR requires full LAC")
                self.record(case=label, status="unsupported", language=language, frontend=frontend, backend="any", lr="pslr", lac="none", workload="configuration", boundary="PSLR requires full LAC; explicit none rejects during validation")
                for lr, lac in (MODES[:1] if smoke else MODES):
                    for fixture in ["primitives", "state"]:
                        label = f"{fixture}-{language}-{frontend}-{lr}-{lac}"
                        grammar = scratch / f"input.{language}"
                        runtime = os.path.relpath(ROOT / "src/lrama/runtime", scratch)
                        source = (fixtures / f"{fixture}.{language}").read_text().replace("@RUNTIME@", runtime).replace("@LR_TYPE@", lr)
                        grammar.write_text(source)
                        lac_guard = f'raise "Wrong LAC mode" unless Parser::LAC_ENABLED == {str(lac == "full").lower()}\n'
                        (scratch / "driver.cr").write_text(lac_guard + (fixtures / f"{fixture}_driver.cr").read_text())
                        recovery = ["-e"] if fixture == "state" else []
                        self.command([cli, *recovery, f"--define=parse.lac={lac}", "--define=lexer.error_token=true", grammar, "-o", scratch / "parser.cr"], label + "-generate")
                        for backend in ["default", "logos"]:
                            flags = ["-Duse_logos_generated_lexer"] if backend == "logos" else []
                            case = label + "-" + backend
                            binary = scratch / "program"
                            command = ["crystal", "build", *flags, scratch / "driver.cr", "-o", binary]
                            unsupported = fixture == "state" and backend == "logos"
                            if unsupported:
                                self.command([*command, "--no-codegen"], case + "-reject", expected_error="Logos generated lexer supports only INITIAL state")
                                self.record(case=case, status="unsupported", language=language, frontend=frontend, backend=backend, lr=lr, lac=lac, workload=fixture, boundary="non-INITIAL states explicitly reject at compile time")
                            else:
                                self.command(command, case + "-build")
                                actual, _ = self.command([binary, backend], case + "-run")
                                expected = (fixtures / "expected-state.jsonl").read_text() if fixture == "state" else "Int32=12 Float64=1.25 String=éword Bytes=7879; Unicode spans and repeated EOF pass\nmalformed diagnostic byte span=19...20\n"
                                if fixture == "primitives" and backend == "logos":
                                    expected += "explicit Logos profile request rejected\n"
                                assert actual == expected, f"{case}: boundary trace differs"
                                self.record(case=case, status="pass", language=language, frontend=frontend, backend=backend, lr=lr, lac=lac, workload=fixture, trace_sha256=hashlib.sha256(actual.encode()).hexdigest())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("suite", choices=["ordinary", "interactions", "boundaries", "smoke"])
    parser.add_argument("--baseline", type=Path, default=ROOT / "temp/c6-main")
    args = parser.parse_args()
    q = Qualification(ROOT / f"temp/c6-{args.suite}-logs")
    try:
        if args.suite == "ordinary":
            q.ordinary(args.baseline.resolve())
        elif args.suite == "interactions":
            q.interactions()
        else:
            q.boundaries(smoke=args.suite == "smoke")
        assert len(q.rows) == {"ordinary": 24, "interactions": 80, "boundaries": 84, "smoke": 10}[args.suite]
    except (AssertionError, OSError) as error:
        (q.work / "incomplete.json").write_text(json.dumps({"suite": args.suite, "complete": False, "error": str(error), "completed_cells": len(q.rows)}, indent=2) + "\n")
        print(str(error), file=sys.stderr)
        return 1
    (q.work / "complete.json").write_text(json.dumps({"suite": args.suite, "complete": True, "cells": len(q.rows)}, indent=2) + "\n")
    print(f"{args.suite}: {sum(r['status'] == 'pass' for r in q.rows)} supported cells pass; {sum(r['status'] == 'unsupported' for r in q.rows)} explicit rejections; {sum(r['status'] == 'fallback_control' for r in q.rows)} unprofiled controls")
    return 0


if __name__ == "__main__":
    sys.exit(main())
