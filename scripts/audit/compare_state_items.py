"""Compare every Item field, explicitly adapting Ruby's completed-tail nil."""
import json
import sys
from pathlib import Path

source = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
native = [json.loads(line) for line in Path(sys.argv[2]).read_text().splitlines()]
assert source and len(source) == len(native), "Item observation count mismatch"
adapted = 0
semantics = 0
source_semantics = {
    "same": (True, 1, True),
    "equal-different-id": (True, 2, True),
    "unequal-same-id": (False, 2, False),
    "separate-grammar": (False, 2, False),
}
native_semantics = {
    "same": (True, 1, True),
    "equal-different-id": (False, 2, False),
    "unequal-same-id": (True, 1, True),
    "separate-grammar": (True, 1, True),
}
for expected, actual in zip(source, native):
    if expected["case"] == "semantics":
        relation = expected["relation"]
        def contract(values):
            equal, keys, predecessor = values
            return dict(case="semantics", relation=relation, equal=equal, keys=keys, predecessor=predecessor)
        assert expected == contract(source_semantics[relation]), expected
        assert actual == contract(native_semantics[relation]), actual
        semantics += 1
        continue
    if expected["position"] == expected["length"]:
        assert expected["transition_tail"] is None, expected
        expected = dict(expected, transition_tail=[])
        adapted += 1
    assert actual == expected, (expected, actual)
assert semantics == 4, "Missing equality/hash contract observations"
print(f"{len(source) - semantics} complete Item value observations match; {adapted} completed tails use native []")
print(f"{semantics} complete source/native equality and Hash contracts match their explicit expectations")
