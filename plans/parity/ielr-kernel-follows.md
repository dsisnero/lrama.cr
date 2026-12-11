# IELR kernel-follow membership — complete at scoped boundaries

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Completed 2026-12-11. Previous: [State Item contract](state-item-contract.md).
Next completed slice: [LALR read/follow propagation](lalr-read-follow-sets.md).

## Audit outcome

The existing native algorithm agrees with the pinned source at the audited
boundary. No production code change was needed. `compute_goto_bitmaps` selects
kernel indices whose next symbol matches the goto and whose remaining suffix
is nullable. `compute_goto_internal_relation` retains every goto's ordered internal
edges. Digraph propagates the indices; `compute_follow_kernel_items` stores a
boolean for every kernel, including false entries, in kernel order.

`State#successor_dependencies` selects nullable nonterminal transitions from the
target state in transition order and caches the result, including empty arrays.
The array is reused for a stable graph. No new mutation/graph-invalidation promise
is made beyond the existing [transition contract](ielr-state-transitions.md).

## Representation and ownership

Source indices use integer bitmaps and native indices use Set(Int32). Native
Digraph unions replace result Sets instead of mutating bases; the audit captures
both the original base contents and object IDs around actual membership
construction. Recomputing membership replaces maps after callers alter boolean
values; metadata does not cache stale caller changes.

Source membership Hashes compare Item keys by object identity; the source probe
asserts this and rejects lookup through fresh same-rule/position Items. Native
membership Hashes use the existing rule-ID/position value contract, and native
specs explicitly allow fresh equivalent Item values to find their entries.
The paired snapshots compare every key's rule ID/position and boolean, not raw
object identity. A 132-kernel parsed fixture has equal Rules with distinct IDs;
none of its true or false entries collapse. Mixing grammars/duplicate rule IDs
remains outside this state-engine lifecycle, as in the [Item contract](state-item-contract.md).
The membership-method ledger row stays partial for source identity/native value
keys. Wider native index domains and malformed graphs remain outside signoff.

## Evidence and gates

- Six native cases cover 132 kernels (alternating nullable/nonnullable suffixes),
  complete false entries, a nullable internal cycle, input Set contents/identity,
  membership reconstruction after caller mutation, an empty graph, and ordered
  successor selection/cache reuse with nonempty and empty results.
- `make spec-kernel-follows`: 20 complete observations match Ruby in both grammar
  frontends. All 17 existing transition/annotation cases, a nullable-cycle case,
  the 132-kernel case and an empty graph emit complete ordered base bitmap maps,
  internal relations, live-goto kernel membership maps and successor dependencies.
  No key/false entry or relation row is filtered; source identity and native value
  lookup expectations are asserted separately. Source boolean metadata and input
  preservation are directly checked.
- Unchanged source `state_spec.rb`: 51 examples pass; `states_spec.rb` filtered
  with `--example '#compute'`: 46 examples pass, including the explicit boolean
  membership regression. Use installed mise Ruby/RSpec and the isolated Git/
  `RUBYLIB=lib:spec` environment in [materialization evidence](state-lookahead-materialization.md).
  The locked full bundle still lacks gems; these are focused source runs.
- Lint (174 files), default/Logos specs (1,043 each), regex inventory (1,294
  declarations / 453 tests), build, generated Logos integration and Alys pass.
  Item (32 values / four explicit equality contracts), aggregation (42),
  follow-bitmaps (34), materialization (14), origins (28), annotations (26),
  transitions (14) and conflicts (42) paired regressions remain green in both
  frontends. Source/dependency pins and regex vocabulary are unchanged.

This closes scoped membership/dependency evidence, not all state behavior. Retain
the existing value Struct and Set backend; no runtime or allocation claim is made.
