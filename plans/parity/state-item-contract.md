# State Item value and progression contract — complete at scoped boundaries

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Completed 2026-12-11. Previous: [LA aggregation](lalr-lookahead-aggregation.md).
Next completed slice: [IELR kernel-follow membership](ielr-kernel-follows.md).

## Fixes and native contract

Native `State::Item` remains a readonly value Struct with rule-ID/position
equality and fresh successor values. Rule and Symbol objects remain shared.
Replacing it with a Ruby-style object pool is not required for the native value
contract, and no allocation/runtime advantage is claimed.

Two concrete failures were reproduced before the fix:

- `Item#hash` overrode the zero-argument method, leaving inherited Struct
  `hash(hasher)` to hash full Rule contents. Direct Item hashes agreed for equal
  Items, but composed hashes such as Array(Item) did not. State kernel arrays are
  dictionary keys. The override now implements `hash(hasher)` using rule ID and
  position, consistently with `==`, for direct and composed keys. A 20-entry
  nested-key Hash and native Set/Hash assertions cover the collection contract.
- At a completed rule, `symbols_after_transition` sliced beyond the RHS and
  raised IndexError before reaching its intended empty-array fallback. A checked
  slice now returns the native empty array, including for empty productions.

## Explicit source/native boundaries

- Ruby memoizes each successor and pools initial Items by Rule identity. Native
  successors are equal values sharing the same Rule; object pooling is not claimed.
  Source Items expose mutable Struct accessors; native fields remain readonly.
- Native Item equality and `predecessor_item_of?` use rule ID and position. Ruby
  Struct `==` and predecessor checks use Rule value equality. Source Hash uses
  Struct `eql?`, which distinguishes separate Rule objects. Native equal Items
  coalesce in Hash/Set. Separate grammars with colliding IDs must not be mixed as
  distinct Item keys; each state engine owns its grammar. State-scoped origin
  cache keys additionally include State identity, as already documented.
- Ruby returns nil from `symbols_after_transition` on completed Items; native
  callers receive Array(Symbol), using []. The paired comparator checks source
  nil and native [] explicitly at precisely those positions. It does not discard
  rows, filter fields, or replace arbitrary nils.
- Value observations cover prepared rules and every valid dot position, including
  empty and completed rules. Missing rule IDs/LHS, arbitrary negative/out-of-range
  positions, Int32 limits, mutable Rule RHS/cache invalidation and broader public
  constructor/accessor equivalence remain unaudited or partial. In particular,
  Ruby memoizes rest counts/next-next symbols while native queries live values.

## Evidence and gates

`make spec-items` compares 32 complete value snapshots from five grammars in each
frontend: initial/empty/nullable/duplicate productions, aliases and Unicode names.
Snapshots contain all predicates, symbol queries and slices, displays, successor
position/Rule identity and predecessor relation. Thirteen completed tails use the
explicit representation boundary. Four additional complete source/native
snapshots verify independently specified equality, Hash and predecessor contracts
for same Rules, equal Rules with different IDs, unequal Rules with the same ID,
and separate grammars. The source probe also asserts successor memoization.

Four native specs cover progression/ownership, Rule/Symbol identity, native
cross-grammar/value semantics, completed tails and direct/composed hash coherence.
The unchanged source `state_spec.rb` passes 51 examples; the source shared-Item
cases pass two examples. Use installed mise Ruby/RSpec, `RUBYLIB=lib:spec`, and
isolated Git config as in [materialization evidence](state-lookahead-materialization.md).
The locked full bundle still lacks gems; focused runs do not replace it.

Lint (172 files), default/Logos specs (1,037 each), regex inventory (1,294
declarations / 453 tests), build, generated Logos integration and Alys pass.
Aggregation (42), follow-bitmaps (34), materialization (14), origins (28),
annotations (26), transitions (14), conflicts (42) and Rule values (41) complete
paired observations remain green in both frontends. Reference and dependency
pins, Set storage and regex discovery vocabulary are unchanged.
