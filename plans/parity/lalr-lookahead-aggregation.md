# LALR lookahead aggregation — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Completed 2026-12-10. Previous: [follow bitmap flow](ielr-follow-bitmaps.md).
Next completed slice: [State Item value/progression contract](state-item-contract.md).

## Implementation

`States#compute_la` indexes grammar Rules by ID once, visits each state's
lookback rows in insertion order, and accumulates all contributing follow Sets
before storing the resulting LA union. Only then does it materialize/assign the
reduction lookahead, once per nonempty row when conflict analysis needs it.
Existing LA entries are unioned rather than overwritten. Empty results create no
LA row; a state with exactly one reduction and no terminal transitions still
gets its LA bitmap but skips reduction-array materialization.

The previous native implementation scanned every grammar rule per state and
materialized a growing union per nonempty contributor. Synthetic rows with sparse
rule IDs (41 and 7), deliberately ordered differently from grammar rules, exposed
both assignment-order and repeated-assignment differences before the change.
The new implementation follows source lookback order; it does not sort results
or substitute reduction order. State and reduction objects remain in place.

All Set unions create new Sets. Neither follow-set contents nor their object
identities change during accumulation. Symbol ordering and private-cache ownership
follow the completed materialization contract. Native writable reduction arrays,
Int32 IDs/positions and tolerance of missing follow-map entries remain existing
boundaries; malformed/inconsistent graphs are not signed off. The method ledger
row stays partial for these boundaries. No runtime speedup is claimed.

## Evidence

- Eight `spec/lookahead_aggregation_spec.cr` cases cover duplicate/converging
  follows, empty and absent lookback rows, one-reduction states with/without shifts,
  preexisting LA values, repeated aggregation, sparse IDs/order, and 200 nonempty
  contributors. Input contents/identity and existing reduction identity are asserted.
  The bounded many-contributor case now materializes once. This is an operation
  count, not a runtime benchmark.
- `make spec-aggregation`: 42 complete observations match Ruby in both grammar
  frontends. Eight synthetic snapshots include raw ordered LA rows, every assignment
  and materialization (including counts), reductions and unchanged-input status.
  Seventeen existing transition/annotation fixtures run in both LALR and IELR modes,
  comparing complete ordered LA projections, transitions, reductions, selected
  lookaheads and conflict counts. No rows or ordering are filtered/sorted away.
- Unchanged source `states_spec.rb --example '#compute'`: 46 examples pass under
  installed mise Ruby/RSpec with `RUBYLIB=lib:spec` and isolated Git configuration.
  The locked bundle still lacks gems, so this is focused source evidence.
- Lint (171 files), default/Logos specs (1,033 each), regex inventory (1,294
  declarations / 453 test rows), build, generated Logos integration and Alys pass.
  Follow-bitmaps (34), materialization (14), origins (28), annotations (26),
  transitions (14) and conflicts (42) complete paired observations stay green in
  both frontends. Source tests and reference/dependency pins are unchanged.

Reproduce the focused source run with the environment documented in
[materialization evidence](state-lookahead-materialization.md), replacing its
example filter with `--example '#compute'`.
