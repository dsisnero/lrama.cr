"""Validate matching outputs and summarize cold/warm allocation measurements."""
import json
from pathlib import Path
import statistics
import sys

scratch = Path(sys.argv[1])
labels = ["set", "packed"]
rows = {
    label: [json.loads(line) for line in (scratch / f"{label}.jsonl").read_text().splitlines()]
    for label in labels
}
assert len(rows["set"]) == len(rows["packed"]), "Missing benchmark rows"
for before, after in zip(rows["set"], rows["packed"]):
    assert (before["scenario"], before["run"]) == (after["scenario"], after["run"])
    for field in ["checksum", "fingerprint", "states", "count", "iterations"]:
        assert before.get(field) == after.get(field), (before["scenario"], field)

results = {
    "baseline_ref": sys.argv[2],
    "comparison_ref": sys.argv[3],
    "platform": (scratch / "platform.txt").read_text().strip(),
    "compiler": (scratch / "compiler.txt").read_text().strip(),
    "workers": 1,
    "runs": rows,
    "retained_storage": [json.loads(line) for line in (scratch / "memory.jsonl").read_text().splitlines()],
}
(scratch / "results.json").write_text(json.dumps(results, indent=2) + "\n")
print("All grammar fingerprints, state counts and micro checksums match.")
print("| Backend | Scenario | Cold ms | Warm mean ms | Warm mean allocated bytes |")
print("| --- | --- | ---: | ---: | ---: |")
for label in labels:
    for scenario in dict.fromkeys(row["scenario"] for row in rows[label]):
        group = [row for row in rows[label] if row["scenario"] == scenario]
        warm = group[1:]
        assert len(warm) >= 2, "At least two warm runs required"
        print(f"| {label} | {scenario} | {group[0]['milliseconds']:.3f} | "
              f"{statistics.mean(row['milliseconds'] for row in warm):.3f} | "
              f"{statistics.mean(row['allocated_bytes'] for row in warm):.0f} |")
print("Retained storage (allocator block sizes, excluding shared/GC metadata):")
for row in results["retained_storage"]:
    print(json.dumps(row))
