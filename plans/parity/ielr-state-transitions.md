# IELR transitions and caches — complete

Baseline: ruby/lrama v0.8.0-193-g6e5d75d9
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

Ported source transition/cache behavior within the existing native state engine.
The [conflict feature](state-conflicts.md) remains intact. Correctness and runtime
are the priorities; this feature does not change bitmap storage or dependencies.

## Implemented behavior

- A lazy `transitions_by_symbol_number` index uses grammar symbol numbers, so
  terminal and nonterminal token-code collisions do not select the wrong action.
  Normal transition and goto consumers use that index. Native transition rebuilds
  also invalidate it; partition caches retain typed action arrays without an
  extra map/copy.
- Transition replacement maps over the live array in place. Updating through an
  earlier handle matches its live symbol, preserving traversal order and avoiding
  duplicates. Populated follow-kernel/always-follow metadata moves from the live
  action with object identity intact. The native goto-follow map moves too.
- Predecessor insertion uses an identity Set, retaining distinct objects with the
  same state ID and preserving first-insertion order.
- Rule-item lookup groups by LHS, source line and dot position, then checks Rule
  semantic equality. Equivalent productions with different IDs remain candidates;
  unrelated locations are excluded. Nullable internal dependencies share a lazy
  symbol index across gotos. Closure assignment invalidates both indexes and
  cached internal dependencies.
- Includes/lookback construction uses the current source's single forward indexed
  walk per rule and reverse suffix-edge insertion, replacing repeated prefix
  walks and token-code matching. Nullable suffix order, empty lookbacks and shared
  reduction targets agree with the source.
- IELR recomputes lookaheads only when splitting adds states. Actual splits reset
  all reduction lookahead/source metadata first; unsplit runs retain their arrays.
  This fixes stale nil/default metadata and avoids an unnecessary unsplit pass.

## Evidence

The first two source-derived native cases failed before implementation: iteration
visited b,d,b instead of b,c,d, and a second stale-handle update left three
transitions instead of two. They now pass with ten additional cases covering the
index, native rebuilding, empty states, predecessor identity, item/closure caches,
nullable relations, and split/unsplit metadata.

`make spec-transitions` compares 14 complete observations with pinned Ruby in both
frontends. Seven graph fixtures compare all transition targets, reduction
lookaheads, includes/lookback/read/follow relations; API sequences additionally
check index caching, visited order, repeated stale updates, populated metadata
identity, closure invalidation and predecessor identity. The initial split-graph
comparison exposed nil-versus-empty reduction metadata; the source phase-four
reset and conditional recomputation fixed it without filtering observations.

Fixtures: `spec/fixtures/state_transitions/cases.json`; adapters:
`scripts/audit/state_transitions.{rb,cr}`; native specs:
`spec/state_transitions_spec.cr`. Outputs remain under `temp/state-transitions/`.
Existing `make spec-conflicts` still matches all 42 observations in both frontends.
Focused unchanged upstream state/states RSpec passes 21 examples (filters:
transition, predecessors_with_item, internal_dependencies, append_predecessor,
includes and lookback).

Gates: lint (161 files), default and Logos suites (969 examples each), build,
generated lexer integration, Alys, regex inventory and both paired targets pass.
No throughput number is claimed; this ports cached/indexed source algorithms and
removes repeated walks rather than selecting another memory representation.

## Native boundaries and remaining work

Native metadata tables accept only Goto keys and non-nil values, so absent values
remain absent rather than Ruby's nil-valued entries; the extra goto-follow cache
is preserved. Flat typed item arrays, object-based diagnostic interpolation,
Array(Symbol) lookahead values and Item value-key semantics remain. These are not
whole-state API parity claims; affected aggregate/helper rows remain partial.
Native transition rebuilding has its existing explicit cache invalidation contract.

Next: [distinct annotation paths and compatibility](ielr-annotation-paths.md),
then remaining state features and runtime/reporting. Do not re-audit completed
features or change dependency/source pins during that work.
