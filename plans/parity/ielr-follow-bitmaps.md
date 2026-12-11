# IELR follow bitmap flow — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Completed 2026-12-10. Previous: [materialization](state-lookahead-materialization.md).
Next completed slice: [LALR lookahead aggregation](lalr-lookahead-aggregation.md).

## Implementation and ownership

`States#compute_always_follows` now explicitly returns its computed bitmap map.
`compute_ielr` passes that exact map to `compute_goto_follows(always_follows)`.
The obsolete `compute_always_follows_bitmaps` reconstruction from state Symbol
arrays is removed. This follows the pinned source's two-pass flow and avoids
rebuilding Sets from materialized arrays. No quantitative speedup is claimed.

Both passes continue to materialize native state metadata through the private
bitmap-to-symbol cache, preserving writable Array(Symbol) APIs and Symbol
identity. Those arrays are independent of the pass-scoped Sets. Mutating state
always-follow arrays between passes cannot affect the supplied bitmap base.

Native Digraph assigns base Sets to result slots initially, but every union
uses nonmutating `Set#|` and replaces the result value. SCC members can share
result Sets, and nodes with no outgoing edges can share their input Set. The
second pass neither changes the input Hash nor mutates its Sets, so copying the
first map is unnecessary during this synchronous construction. The map is local
to the two passes, before graph splitting. Callers must not mutate its Sets while
propagation runs; no concurrent mutation contract is added. Materialized state
arrays remain independent even when the temporary map is later mutated/cleared.

The existing deliberate representation boundary remains: Ruby state follow
metadata uses integer bitmaps, while native metadata uses Symbol arrays. The two
follow-method ledger rows remain partial for that boundary and native integer
limits; the scoped direct-flow implementation is complete.

## Evidence and gates

- Five native cases in `spec/follow_bitmaps_spec.cr` cover two-pass cycles,
  empty Sets/shared dependencies/high positions, unchanged input contents and
  object identity, exact map forwarding through `compute_ielr`, mutation of
  symbol metadata between passes, later input mutation, and an empty graph.
  The test Engine raises if the removed reconstruction helper is called.
- `make spec-follow-bitmaps` compares 34 complete observations across all seven
  transition and ten annotation fixtures, including recursion, nullable rules,
  multiple predecessors, nested rules and high symbol numbers. Each case emits
  every first-pass bitmap, materialized always/goto follows and dependency row,
  followed by complete resulting IELR kernel/transition/reduction rows and conflict
  counts. Both native grammar frontends match Ruby without filtering rows.
- The unchanged source `states_spec.rb --example compute_goto_follows` passes
  one example, including its prohibition on `Bitmap.from_array` in the second
  pass. Run it with installed mise Ruby/RSpec and `RUBYLIB=lib:spec` using the
  [materialization reproduction environment](state-lookahead-materialization.md).
  The locked bundle still lacks gems; this is focused, not full-bundle evidence.
- Lint (169 files), default and Logos specs (1,025 each), regex inventory
  (1,294 declarations / 453 tests), build, generated Logos integration and Alys
  pass. Materialization (14), origins (28), annotations (26), transitions (14)
  and conflicts (42) complete paired observations remain green in both frontends.

Source/dependency pins and regex discovery vocabulary are unchanged. Continue the
existing state engine and Set bitmap backend. Resolver re-audit remains deferred.
