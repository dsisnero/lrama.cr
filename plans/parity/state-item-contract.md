# State Item value and progression contract — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Previous: [completed LALR lookahead aggregation](lalr-lookahead-aggregation.md).

## Intake and scope

The source now pools initial Items per Rule object and memoizes each next-position
Item. Native `State::Item` is an existing value Struct keyed by rule ID/position,
with fresh value construction at each transition. Its resolved LHS display is
already implemented. Source identity maps and native value-keyed maps remain an
explicit boundary in the ledger; do not replace the Struct just to imitate Ruby
object allocation. Correctness and runtime take priority over memory experiments.

## Ordered next work

1. Run the AGENTS.md resume gates. Read `lrama/lib/lrama/state/item.rb`, its nearest
   source specs, native `src/lrama/state/item.cr`, and the source shared-item tests
   at the start of `states_spec.rb`. Inspect native dictionary/hash consumers.
2. Characterize valid dot positions (including empty/completed rules), symbol
   slices, displays, progression, equality and hash-key behavior. Cover separate
   grammars, distinct Rules sharing IDs, and equal Rules with different IDs.
   Separate source value observations from its object-identity/cache assertions.
3. Fix concrete semantic gaps if found; explicitly record which identity/pooling
   expectations are replaced by native value semantics. Preserve Rule/Symbol
   identity where behavior requires it. Do not claim equivalent object pooling
   or a runtime win without evidence. Keep malformed/out-of-domain behavior scoped.
4. Compare full source/native observations in both grammar frontends and retain
   aggregation, follow-bitmaps, materialization, origins, annotations, transitions
   and conflict gates. Update actual Item/constructor ledger rows, not whole-class
   claims inferred from graph equality.
5. Run lint, test, inventory, build, spec-logos and spec-alys. Refresh evidence and
   main handoff; commit completed work, pull with rebase, push and verify status.

After this slice, revisit remaining changed state-analysis contracts under the
[upstream upgrade order](upstream-upgrade.md#ordered-subsequent-areas), then
runtime/codegen and CLI/reporting. The resolver re-audit stays deferred. Leave
reference checkouts, dependencies, Set storage and regex discovery unchanged.
