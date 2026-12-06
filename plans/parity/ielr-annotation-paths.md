# IELR contribution paths and compatibility — complete

Baseline: ruby/lrama v0.8.0-193-g6e5d75d9
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

Ported annotation paths within the existing native state engine. Runtime and
correctness remain the priorities; Set bitmap storage and dependency/source pins
are unchanged. [Transitions](ielr-state-transitions.md) and
[conflicts](state-conflicts.md) retain their existing evidence.

## Implemented behavior

- `append_annotation_list` retains distinct contribution matrices in arrival order,
  deduplicating by origin state ID, token/action objects and matrix contents.
  Optional receiving-state indexes are shared only within a propagation pass;
  independent calls rebuild them. Caller arrays and existing matrices are preserved.
- Contributions now use native Bitmap sets of containing-state kernel indices,
  replacing Item-to-Bool hashes. Nil means always, an empty set means never, and
  nonempty sets mean conditional. `contributed?` accepts an index;
  `dominant_contribution` requires the containing kernels explicitly. The obsolete
  matrix-union helper is removed. Origin-state kernel order is never substituted.
- Manifestation copies contributions from cached LHS maps into indices, with
  unconditional shifts and completed matching-rule reductions. Inadequacy action
  objects are copied as in the source.
- Predecessor propagation translates indices, including enclosing-rule kernels
  outside the transition lane. Unconditional checks are scoped by token/kernel
  per call; always/never-only paths stop. Supplied annotation subsets propagate.
- Work queues track queued state IDs, share insertion indexes and retry only new
  or changed matrices. Native snapshots copy their mutable bitmap sets before
  propagation, so cycles and in-place set changes remain pending.
- Compatibility caches stored and incoming dominant contributions, including nil;
  lookahead assignment invalidates stored results. Equal/unrecomputed lookaheads
  bypass evaluation, and an empty dominant action list remains distinct from nil.
  Incoming evaluations are shared while choosing among isocores.
- Filters union contributing tokens without duplicates and share the LALR isocore's
  cache. Empty filters skip lookahead work; states without annotations initialize
  empty lookaheads once. Merging revisits processed successors and stops at the
  first unprocessed successor, preserving both caller maps.

## Evidence

Two initial native cases failed before implementation: merging modified an
existing path and made conflicting paths appear compatible. Both now pass.
`spec/state_annotation_paths_spec.cr` and `spec/support/annotation_paths.cr` cover
32 cases derived from pinned `state_spec.rb`/`states_spec.rb`: matrix arrival order,
identity keys, nil/empty/nonempty paths, kernel/token indices above a machine word,
containing kernel order, out-of-lane propagation, cache reuse/invalidation,
manifestation, nonassoc empty dominance, cyclic retries and split integration.

`make spec-annotations` compares 26 complete JSON observations with pinned Ruby in
both frontends. Sixteen API/cache/propagation observations and ten full IELR graphs
include every kernel, transition target, reduction/lookahead, annotation origin,
action/matrix and filter. Fixtures derive from source `ielr/` and integration
examples (multiple predecessors, nested tails, Fig. 5, recursive, nonassoc and wide
tokens); only C scaffolding is omitted. No differing observation is filtered.
Adapters: `scripts/audit/annotation_paths.{rb,cr}`; fixtures:
`spec/fixtures/annotation_paths/cases.json`; scratch: `temp/annotation-paths/`.
Existing 14 transition and 42 conflict observations still match both frontends.
Focused unchanged upstream RSpec passes 45 examples for compatibility, bitmap
contributions, filters, manifestation/propagation/insertion, work queues and state
merging/selection.

Final gates: lint (163 files), default/Logos specs (1,001 each), build, generated
lexer integration, Alys and regex inventory pass. This is behavioral and regression
evidence; no measured throughput claim is made.

## Native boundaries and next work

Bitmap is Set(Int32), not an arbitrary-width integer; lookaheads remain mutable
Array(Symbol) values instead of source bitmaps. Item is a value Struct keyed by
rule ID/dot position, so kernel/lookahead/LHS maps do not distinguish two equal
Item values as Ruby identity maps do. Kernel arrays remain fixed during splitting,
matrices fixed during a shared insertion pass, and stored lookaheads change via
the setter, following source cache lifetimes. Native bitmap sets are mutable;
work-queue snapshots copy them, but callers must not mutate hashed insertion keys
while sharing an insertion index. Source mutable annotation setters and textual
annotation reporting remain unported. These limits keep affected rows partial.

Next: [predecessor origins and dependency construction](ielr-predecessor-origins.md),
then remaining state/runtime/reporting work. Do not repeat completed re-audits.
