"""Replay pinned, independently recorded events in native generated parsers."""
import json
import os
from pathlib import Path
import struct
import subprocess

ROOT = Path(__file__).resolve().parents[3]
HERE = Path(__file__).resolve().parent
WORK = ROOT / "temp/pslr-regressions"


def execute(command, log):
    with log.open("w") as output:
        result = subprocess.run(command, cwd=ROOT, stdout=output, stderr=subprocess.STDOUT)
    if result.returncode:
        raise RuntimeError(f"{command}: {log.read_text()}")


def check_frontend(native, expected, log):
    execute([str(native), "--frontend"], log)
    actual = log.read_text().strip()
    assert actual == expected, f"Grammar frontend mismatch: requested {expected}, compiled {actual}"


def events(text, terminals):
    result = []
    for line in text.splitlines():
        kind, *args = line.split()
        name = lambda number: "$undefined" if int(number) == -1 else terminals[int(number)]
        hex_text = lambda value: "" if value == "-" else value
        if kind == "T":
            result.append([kind, name(args[0]), hex_text(args[1]), hex_text(args[2])])
        elif kind == "L":
            result.append([kind, name(args[0]), hex_text(args[1])])
        elif kind == "R":
            result.append([kind, int(args[0]), list(map(int, args[1:]))])
        elif kind == "E":
            result.append([kind, int(args[0]), sorted(map(name, args[1:]))])
        elif kind != ".":
            result.append([kind])
    return result


def main():
    WORK.mkdir(parents=True, exist_ok=True)
    (WORK / "tmp").mkdir(exist_ok=True)
    os.environ.setdefault("TMPDIR", str(WORK / "tmp"))
    os.environ.setdefault("CRYSTAL_CACHE_DIR", str(ROOT / ".crystal-cache"))
    corpus = json.loads((ROOT / "spec/fixtures/pslr_conformance/runtime.json").read_text())
    configurations = observations = 0
    for frontend in ["default", "logos"]:
        native = WORK / f"native-{frontend}"
        command = ["crystal", "build", str(HERE / "native.cr"), "-o", str(native)]
        if frontend == "logos":
            command.append("-Duse_logos_lexer")
        execute(command, WORK / f"build-{frontend}.log")
        check_frontend(native, frontend, WORK / f"frontend-{frontend}.log")
        os.environ["C5_NATIVE"] = str(native)
        for entry in corpus["entries"]:
            for canonical in [False, True]:
                label = f"{frontend}-{entry['spec']['name']}-{'canonical' if canonical else 'merged'}"
                directory = WORK / label
                directory.mkdir(exist_ok=True)
                source = directory / "grammar.json"
                source.write_text(json.dumps(entry["spec"]))
                command = ["ruby", str(HERE / "adapter.rb"), str(source), str(directory)]
                if canonical:
                    command.append("--canonical")
                execute(command, directory / "adapter.log")
                result = json.loads((directory / "result.json").read_text())
                assert result["status"] == entry["status"], (label, result)
                if result["status"] == "ok":
                    if canonical:
                        assert len(result["tables"]["actions"]) == entry["canonical_states"], label
                    terminals = ["$end"] + [token["name"] for token in entry["spec"]["tokens"]]
                    for sample in entry["inputs"]:
                        data = bytes.fromhex(sample["hex"])
                        run = subprocess.run(result["parser"], input=struct.pack("<I", len(data)) + data,
                                             stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=30)
                        assert run.returncode == 0, (label, run.stderr)
                        actual = events(run.stdout.decode(), terminals)
                        assert actual == sample["events"], (label, sample["hex"], sample["events"], actual)
                        observations += 1
                configurations += 1
                print(f"PASS {label}", flush=True)
    print(f"PASS {configurations} generated configurations, {observations} complete event traces")


if __name__ == "__main__":
    main()
