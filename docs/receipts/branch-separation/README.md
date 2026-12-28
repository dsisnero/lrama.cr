# Generator core and ergonomics branch separation

User requested a clean, correct, compiling divergent generator baseline with
new ergonomics branched from it. [Policy](../../branch-policy.md).

`feat/crystal-generator-core` starts at pre-E1 checkpoint `1372310`. Its source,
specs, Makefile, pins and ledger export remain byte-identical to that accepted
checkpoint: [Git object proof](core-inputs.json). E1's native API stays on the
child. Existing `feat/crystal-idiomatic-generator` history is preserved at
`a51cb13`; no reset, force-push, branch deletion or stash application occurs.

Fresh core gates: preflight, lint (280 files), default/actual Logos (1,919 specs
each), generated lexer contracts and `make build` pass. [Commands](core-gates.json).
Log hashes refer to original raw output; archived text strips ANSI and normalizes
the workspace path. Full C1-C6 acceptance remains retained evidence at the exact
same runtime/test input checkpoint; no behavioral change or invented Red occurs.

Root inventory still exits 2 with the known preserved shared-store/export
mismatch. A fresh real committed clone at `a8c42bb`, with no inherited store,
passes inventory for all 1,982 rows with the known 17 provider warnings and stays
clean: [result](core-clean-inventory.json), [log](core-clean-inventory.txt). The
core is an accepted native generator baseline, not whole-port/vendor equivalence.
Counts/pins are unchanged.

## Ergonomics child

`feat/crystal-generator-ergonomics` preserves E1 history at `a51cb13` and merges
accepted core documentation forward. Only the handoff and canonical plan conflict;
no production conflict/repair occurs. [Input proof](ergonomics-inputs.json) retains
identical source/spec/Makefile/pin/ledger objects to the prior fully accepted E1
checkpoint. Its full CRG/generated API acceptance remains retained at those exact
inputs; this branch-only organization does not invent a behavioral Red or rerun
unrelated acceptance.

Fresh ergonomics preflight, lint (283), default/actual Logos (1,930 each), generated
lexer contracts and `make build` pass: [commands](ergonomics-gates.json). Root
inventory retains the same preserved shared-store/export mismatch. A fresh real
committed clone at `323035a` audits 1,982 rows with the known 17 warnings and stays
clean: [result](ergonomics-clean-inventory.json), [log](ergonomics-clean-inventory.txt).
[Ancestry](ancestry.json) proves the accepted core tip is an ancestor of the child,
while E1 is absent from core's ancestry. Main and the original integration branch
stay unchanged; no new parity claim occurs. Branch separation is complete; ongoing
work follows each branch's canonical queue and the shared branch policy.
