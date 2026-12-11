# LALR read/follow propagation — complete at scoped boundaries

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Completed 2026-12-11. Previous: [kernel-follow audit](ielr-kernel-follows.md).
Next completed review: [state-analysis delta closeout](state-analysis-closeout.md).

## Audit outcome

The existing native algorithm matches the pinned source for prepared valid LR0
graphs. No production code change was needed. Direct-read sets contain the target
state's terminal symbols, including EOF. Reads edges select nullable nonterminal
gotos in target-transition order. Digraph propagates reads over those edges and
follows over the already audited includes relation; complete output map insertion
order agrees with source. Empty graphs/sets remain represented, not filtered out.

The local `source-reads` fixture retains the grammar topology of unchanged
`lrama/spec/fixtures/states/reads_relation.y`, omitting unrelated comments and
prologue/epilogue. Existing transition/annotation and nullable-cycle fixtures add
recursion, nullable suffixes, conflicts and symbols above index 128.

## Set ownership and public projections

Native Digraph unions allocate replacement result Sets. Neither pass mutates
its input map values: contents and Set object IDs are checked around cyclic
read/follow propagation. However a node with no outgoing edges can share its
result Set with its base, and SCC members can share a result Set. The audited
private bitmap maps are not promised independent writable copies. Tests retain
this behavior instead of demanding unconditional cloning.

Public `direct_read_sets`, `read_sets` and `follow_sets` remain independent
symbol-array projections through the private materialization cache. Mutating
those arrays does not change raw bitmap storage. Phase reconstruction after
`clear_look_ahead_sets` reproduces complete contents.

## Missing-base boundary

Native read/follow methods retain their existing empty-Set fallback for missing
input map entries. In four controlled private-method observations (read/follow,
with/without an edge to the absent node), native returns `[[0], [0], []]`. Source
returns `[[0], [0], nil]` without that edge and raises TypeError when a union
reaches the absent node. These are malformed/incomplete phase inputs, not
prepared valid grammar behavior. The comparator verifies each runtime's exact
outcome separately; it does not equate errors/nil with valid empty sets or alter
valid snapshots. Both propagation-method ledger rows remain partial for this
boundary and native domains. No broader malformed-graph parity is claimed.

## Evidence and gates

- Eight native cases cover EOF-bearing gotos, no-edge Set sharing, cycles through
  both phases with indices 0/65/130, input contents/identity, phase reconstruction and
  projection mutation, empty graphs and the four missing-base fallbacks.
- `make spec-read-follow`: 20 complete valid phase snapshots match Ruby in both
  grammar frontends, plus four explicitly different missing-base outcomes per
  frontend. Each valid snapshot contains all direct/read/follow bitmap rows,
  reads/includes edges and input-preservation observations, preserving order.
  Valid rows are compared exactly; the malformed cases have separate expectations.
- Unchanged source `states_spec.rb` filtered with `--example '#compute' --example
  '#reads_relation'`: 47 examples pass using installed mise Ruby/RSpec, isolated
  Git config and `RUBYLIB=lib:spec`. Reproduction environment is in
  [materialization evidence](state-lookahead-materialization.md). The locked full
  bundle still lacks gems; focused tests do not replace a full locked run.
- Lint (176 files), default/Logos specs (1,051 each), regex inventory (1,294
  declarations / 453 test rows), build, generated Logos integration and Alys pass.
  Kernel-follow (20), Item (32 values / four explicit equality contracts),
  aggregation (42), follow-bitmaps (34), materialization (14), origins (28),
  annotations (26), transitions (14) and conflicts (42) paired regressions stay
  green in both frontends. Reference/dependency pins and regex vocabulary remain.

This is scoped propagation evidence, not whole-class state signoff. Retain the
existing state engine, Set storage and native value Items. No speedup/allocation
claim is made; resolver re-audit stays deferred.
