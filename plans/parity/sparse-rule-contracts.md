# Sparse rule construction and query contracts (queued)

Source `lrama/lib/lrama/grammar/rule.rb:35-53` initializes omitted `_rhs` and `rhs`
to nil. Native currently initializes both to empty arrays. These are observable
public constructor/accessor values, independent of supported prepared-rule arrays.

First Red: a newly constructed Rule must expose nil for both omitted arrays,
then distinguish omitted/nil from explicit empty and nonempty arrays while retaining
replacement-array identity. Preserve source equality and raw optional metadata.

Carry nullable storage through native lowering/state/report/generator consumers
using explicit guards where a prepared RHS is required. Do not substitute empty
arrays for missing metadata to make existing queries pass. Characterize sparse
queries and valid location/literal/explicit-tag action projections, then prepare
and execute ordinary, empty, midrule and parameterized rules. Existing rule-code,
normalized-registry, lowering, state, report, diagram and runtime evidence remains
acceptance coverage. Source invalid-call exception classes and collection freezing
must stay explicit; do not broaden a nil constructor fix into a false whole-class
completion claim.

Exit: source-derived constructor/identity/query Red/Green evidence, complete paired
raw/prepared/state/error snapshots, both frontend/generated lexer modes, lint/test/
inventory and relevant generated/runtime/report gates; updated scoped decisions,
next state/report/CLI capability phase, commit/rebase/push/clean synchronization.
