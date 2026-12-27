"""Measure repeated C6 generation/runtime only after executable semantic checks."""
import hashlib
import json
from pathlib import Path
import os
import platform
import statistics
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[2]
PIN = "c4155c40cca72ae039ac2c4a948103455e744b2f"


def main():
    baseline = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else ROOT / "temp/c6-main"
    assert subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=baseline, text=True).strip() == PIN
    out = ROOT / "temp/c6-performance"
    out.mkdir(parents=True, exist_ok=True)
    for name in ['results.json', 'report.md', 'compatibility.json', 'complete.json']:
        (out / name).unlink(missing_ok=True)
    (out / 'incomplete.json').write_text(json.dumps({'complete': False, 'phase': 'preparing semantic proofs'}) + '\n')
    os.environ.setdefault("CRYSTAL_CACHE_DIR", str(ROOT / ".crystal-cache"))
    os.environ.setdefault("TMPDIR", str(ROOT / "temp/c6-tmp"))
    cases = ROOT / "spec/fixtures/product_qualification/performance.json"
    driver = ROOT / "scripts/benchmarks/product_driver.cr.in"
    results = {}
    works = {}
    proofs = {}

    def command(args, cwd, log):
        started = time.monotonic()
        with log.open("w") as f:
            code = subprocess.call(list(map(str, args)), cwd=cwd, stdout=f, stderr=subprocess.STDOUT)
        if code:
            raise RuntimeError(f"{log}: exit {code}: {log.read_text(errors='replace')[-3500:]}")
        return time.monotonic() - started

    for version, checkout in [("main", baseline), ("current", ROOT)]:
        work = checkout / "temp/c6-perf"
        work.mkdir(parents=True, exist_ok=True)
        (work / "generate.cr").write_text((ROOT / "scripts/benchmarks/product.cr").read_text())
        flags = ["-Dc6_baseline"] if version == "main" else []
        command(["crystal", "build", "--release", *flags, work / "generate.cr", "-o", work / "generate"], checkout, out / f"{version}-build-generator.log")
        command([work / "generate", cases, driver, work, "1"], checkout, out / f"{version}-prepare.jsonl")
        command(["crystal", "build", "--release", work / "program.cr", "-o", work / "program"], checkout, out / f"{version}-build-runtime.log")
        proof_log = out / f"{version}-proof.jsonl"
        command([work / "program", "--prove"], checkout, proof_log)
        proofs[version] = [json.loads(line) for line in proof_log.read_text().splitlines()]
        works[version] = work
    main_proofs = proofs['main']
    current_proofs = [row for row in proofs['current'] if row['lr'] != 'pslr']
    assert len(main_proofs) == 8 and len(proofs['current']) == 12
    def semantic_projection(row, version):
        result = dict(row)
        if row['workload'] == 'recovery-malformed':
            expected_message = 'syntax error, expected: 258' if version == 'main' else 'syntax error, expected: NUM'
            expected_labels = [] if version == 'main' else [[0, 1]]
            assert row['diagnostics'] == [[expected_message, expected_labels]], row
            assert row['error_offsets'] == [[0, 1]], row
            # Main's token-name display and location-label TODO are explicit
            # presentation boundaries. Both actual error-token offsets agree.
            result['diagnostics'] = [['syntax error, expected: NUM', [[0, 1]]]]
        return result
    main_semantics = [semantic_projection(row, 'main') for row in main_proofs]
    current_semantics = [semantic_projection(row, 'current') for row in current_proofs]
    assert main_semantics == current_semantics, "Behavior differs: do not start timing qualification"
    compatibility = {'baseline': PIN, 'raw': proofs, 'matched_semantic_projection': main_semantics, 'presentation_boundaries': ['main displays numeric token ID 258; current displays NUM', 'main emits no diagnostic labels; current labels 0...1; actual observed error-token offsets match 0...1 on both']}
    (out / 'compatibility.json').write_text(json.dumps(compatibility, indent=2) + '\n')
    print("Common status/result/action/error-position proofs match; diagnostic presentation extensions recorded; starting measurements", flush=True)
    for version, checkout in [("main", baseline), ("current", ROOT)]:
        work = works[version]
        cold_execution = []
        for proof in proofs[version]:
            for run in range(3):
                log = out / f"{version}-cold-{proof['workload']}-{proof['lr']}-{run}.jsonl"
                command([work / "program", "--cold-only", f"--only={proof['workload']}/{proof['lr']}"], checkout, log)
                rows = [json.loads(line) for line in log.read_text().splitlines()]
                assert [row for row in rows if row['kind'] == 'proof'] == [proof]
                metrics = [row for row in rows if row['kind'] == 'cold-runtime']
                assert len(metrics) == 1
                cold_execution.append(dict(metrics[0], run=run))
        process_runs = []
        for run in range(3):
            log = out / f"{version}-process-{run}.jsonl"
            elapsed = command([work / "generate", cases, driver, work, "1"], checkout, log)
            process_runs.append({"seconds": elapsed, "metrics": [json.loads(line) for line in log.read_text().splitlines()]})
        warm_log = out / f"{version}-warm.jsonl"
        command([work / "generate", cases, driver, work, "4"], checkout, warm_log)
        runtime = out / f"{version}-runtime.jsonl"
        command([work / "program"], checkout, runtime)
        results[version] = {"cold_execution": cold_execution, "process_runs": process_runs, "warm": [json.loads(line) for line in warm_log.read_text().splitlines()], "execution": [json.loads(line) for line in runtime.read_text().splitlines()]}
        print(f"{version}: generation and checked runtime measured", flush=True)
        assert [row for row in results[version]['execution'] if row['kind'] == 'proof'] == proofs[version]
    results['scope'] = {"baseline": PIN, "inputs_sha256": hashlib.sha256(cases.read_bytes()).hexdigest(), "process_cold": "fresh native process; OS/filesystem/compiler caches not purged", "warm": "four generations/process; discard run zero", "cold_runtime": "three fresh processes per grammar; first checked parse, excluding process startup and parser construction", "runtime": "release, 100 warmups, three runs of 2000 checked parses; reused parser, new lexer; action assertions included", "table_sizes": "packed yytable entries and payload bytes of eight Int32 parser arrays; excludes object capacity/overhead and scanner/profile auxiliary tables", "pslr": "current-only; absent from pinned main; manual expected actions/results checked"}
    results['environment'] = {"platform": platform.platform(), "logical_cpus": os.cpu_count(), "crystal": subprocess.check_output(['crystal', '--version'], text=True).strip(), "shard_lock_sha256": hashlib.sha256((ROOT / 'shard.lock').read_bytes()).hexdigest()}
    (out / "results.json").write_text(json.dumps(results, indent=2) + "\n")
    lines = ["# C6 measured workloads", "", "Common status/result/action/error-position projections match before timing. Raw diagnostic presentation differences are retained in compatibility.json. PSLR has no main comparator.", "", "| Version | Workload | LR/LAC | Generation warm median ms | Parse median ms / 2000 | Allocation bytes / 2000 | States | Packed table entries | Source bytes |", "|---|---|---|---:|---:|---:|---:|---:|---:|"]
    for version in ['main','current']:
        warm = results[version]['warm']
        for proof in [r for r in results[version]['execution'] if r['kind']=='proof']:
            key = (proof['workload'],proof['lr'])
            g = [r for r in warm if (r['workload'],r['lr'])==key and r['run']>0]
            r = [r for r in results[version]['execution'] if r['kind']=='runtime' and (r['workload'],r['lr'])==key]
            assert len(g)==3 and len(r)==3
            lines.append(f"| {version} | {key[0]} | {key[1]}/{proof['lac']} | {statistics.median(x['generation_ms'] for x in g):.3f} | {statistics.median(x['milliseconds'] for x in r):.3f} | {int(statistics.median(x['allocated_bytes'] for x in r))} | {g[0]['states']} | {g[0]['table_entries']} | {g[0]['source_bytes']} |")
    lines += ['', '| Version | Workload | LR | Fresh-process generation median ms | Generation allocation bytes | First parse median µs | First parse allocation bytes |', '|---|---|---|---:|---:|---:|---:|']
    for version in ['main', 'current']:
        for proof in [r for r in results[version]['execution'] if r['kind'] == 'proof']:
            key = (proof['workload'], proof['lr'])
            g = [r for run in results[version]['process_runs'] for r in run['metrics'] if (r['workload'], r['lr']) == key]
            c = [r for r in results[version]['cold_execution'] if (r['workload'], r['lr']) == key]
            assert len(g) == 3 and len(c) == 3
            lines.append(f"| {version} | {key[0]} | {key[1]} | {statistics.median(x['generation_ms'] for x in g):.3f} | {int(statistics.median(x['allocated_bytes'] for x in g))} | {statistics.median(x['milliseconds'] for x in c)*1000:.2f} | {int(statistics.median(x['allocated_bytes'] for x in c))} |")
    (out / "report.md").write_text('\n'.join(lines)+'\n')
    (out / 'incomplete.json').unlink()
    (out / 'complete.json').write_text(json.dumps({'complete': True, 'baseline': PIN, 'common_proofs': 8, 'current_only_pslr_proofs': 4, 'cold_parse_runs': 60, 'warm_parse_runs': 60}) + '\n')
    print("Common semantic projections match; raw diagnostic presentation differences retained; no optimization claim")


if __name__ == "__main__":
    main()
