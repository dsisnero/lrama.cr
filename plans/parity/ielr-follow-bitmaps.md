# IELR follow bitmap flow — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Previous: [completed materialization/cache isolation](state-lookahead-materialization.md).

## Scope

The source `States#compute_always_follows` returns its computed bitmap map;
`compute_ielr` passes that map directly to `compute_goto_follows(always_follows)`.
Native code currently materializes symbol arrays for state metadata, then
`compute_always_follows_bitmaps` reconstructs the same sets for the next Digraph.
Continue the established state engine and Set bitmap backend. Correctness and
runtime take priority; resolver re-audit remains deferred.

## Ordered next work

1. Run the resume gates in AGENTS.md and read the source follow methods plus
   `lrama/spec/lrama/states_spec.rb` → `describe '#compute_goto_follows'`.
2. Characterize map/Set ownership across the two Digraph passes, including
   cycles, empty sets and mutation. Read native `Digraph#compute` before deciding
   whether copying is needed; source integer values are immutable.
3. Pass the computed always-follow map directly to the goto-follow pass while
   preserving native Array(Symbol) state metadata and its documented ownership.
   Retire reconstruction only after proving it is unused. Do not prematurely
   change state metadata into bitmaps; that is a separate API decision.
4. Compare complete follow contents and resulting LALR/IELR graphs with Ruby.
   Retain the materialization, origins, annotations, transitions and conflicts
   paired gates. Add a native assertion that the second pass does not reconstruct
   bitmaps from symbol arrays. Make no quantitative speed claim without measurement.
5. Run lint, test, inventory, build, spec-logos and spec-alys; update ledger and
   plans, commit, pull with rebase, push and verify clean/up-to-date status.

The source test can run with installed mise Ruby/RSpec, `RUBYLIB=lib:spec` and
isolated Git configuration as described in the previous feature page. The locked
bundle lacks gems; do not install/update dependencies just to resume.

After this slice, inspect the remaining changed LALR/IELR contracts in the
[upstream upgrade order](upstream-upgrade.md#ordered-subsequent-areas), then
runtime/codegen and CLI/reporting. Missing ledger rows mean unaudited behavior.
