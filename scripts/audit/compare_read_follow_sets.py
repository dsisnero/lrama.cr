"""Compare complete phases and separately specified malformed-base outcomes."""
import json
import sys
from pathlib import Path

source = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
native = [json.loads(line) for line in Path(sys.argv[2]).read_text().splitlines()]
assert source and len(source) == len(native), "Phase observation count mismatch"
boundaries = set()
phases = 0
for expected, actual in zip(source, native):
    if expected[0] == "missing":
        _, phase, edge, _ = expected
        assert phase in ("read", "follow") and isinstance(edge, bool)
        key = (phase, edge)
        assert key not in boundaries, "Duplicate missing-base case"
        boundaries.add(key)
        source_outcome = ["error", "TypeError"] if edge else ["ok", [[0], [0], None]]
        assert expected == ["missing", phase, edge, source_outcome], expected
        assert actual == ["missing", phase, edge, ["ok", [[0], [0], []]]], actual
    else:
        assert expected[0] == "phases" and actual == expected, (expected, actual)
        phases += 1
assert boundaries == {(phase, edge) for phase in ("read", "follow") for edge in (False, True)}
assert phases == 20, "Missing complete phase snapshots"
print(f"{phases} complete read/follow phase observations match; four explicit missing-base boundaries verified")
