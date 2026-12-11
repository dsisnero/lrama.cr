# LALR lookahead aggregation — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Previous: [completed direct IELR follow bitmap flow](ielr-follow-bitmaps.md).

## Scope and intake

Source `States#compute_la` builds a rule-ID index, visits each state's ordered
lookback rows, unions all contributing follows, and materializes each needed
reduction once after aggregation. Native code scans all grammar rules for every
state and materializes a growing union after every nonempty contributing goto.
The existing full-content probes agree on their fixtures; this is not evidence
of a newly found semantic failure. Adapt the established native engine while
preserving order, state/reduction identity and mutable Set ownership.

## Ordered next work

1. Run AGENTS.md's resume gates. Read both `compute_la` implementations and source
   states specs. Inspect `State#set_look_ahead`, reduction selection and existing
   materialization tests before changing assignment frequency or order.
2. Add characterization for several lookbacks on one reduction, empty follows,
   one-reduction/no-terminal-transition states, rule-ID lookup and insertion order.
   Preserve full LA and reduction observations; do not sort away ordering changes.
3. Accumulate the follows once per lookback row and materialize only the final
   union where needed. Keep input follows unchanged. Use a bounded counting
   fixture to establish materialization frequency; do not claim runtime speedup
   without measurement. Native integer and mutable-array boundaries stay explicit.
4. Retain the follow-bitmaps, materialization, origins, annotations, transitions
   and conflicts paired gates. Run lint, test, inventory, build, spec-logos and
   spec-alys; update ledger/evidence and main handoff, commit, pull/rebase and push.

After this feature, continue the remaining changed state-analysis contracts from
[the upstream upgrade order](upstream-upgrade.md#ordered-subsequent-areas), then
runtime/codegen and CLI/reporting. Initial Item pooling/value identity and other
partial state rows still need scoped decisions; do not infer whole-class parity
from green graph fixtures. Resolver re-audit remains deferred. Leave reference
checkouts, dependency pins and regex inventory vocabulary unchanged.
