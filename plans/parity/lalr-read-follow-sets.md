# LALR read/follow propagation — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Previous: [completed IELR kernel-follow audit](ielr-kernel-follows.md).

## Scope

The classic LALR propagation methods exist natively but their ledger rows are
still unaudited: `compute_direct_read_sets`, `compute_reads_relation`,
`compute_read_sets` and `compute_follow_sets`. Existing graph probes provide
regression evidence; add direct phase/ownership contracts before closing these
rows. Keep the existing Digraph and Set backend, not a parallel implementation.

## Ordered next work

1. Run AGENTS.md's resume gates. Read source/native propagation methods and
   nearest source states specs. Use completed includes/lookback, aggregation and
   materialization evidence instead of repeating those audits.
2. Compare complete ordered direct/read/follow bitmaps and reads edges for empty,
   nullable, recursive/cyclic and high-token grammars. Include EOF-bearing gotos
   and empty sets. Verify propagation against the source, preserving row order.
3. Characterize native base/result Set ownership through both Digraph passes;
   do not assume separate values where nodes without edges share Sets. Ensure
   propagation does not mutate input sets. Keep public symbol-array projections
   and private materialization caching at their documented boundaries.
4. Native read/follow methods currently substitute empty bases for missing map
   entries; source passes its maps directly. Decide/document the malformed-graph
   boundary from characterization without weakening valid-grammar assertions.
5. Retain kernel-follow, Item, aggregation, follow-bitmaps, materialization,
   origins, annotations, transitions and conflicts paired gates. Run lint, test,
   inventory, build, spec-logos and spec-alys. Refresh ledger/evidence/main plan,
   commit, pull with rebase, push and verify clean/up-to-date status.

After this slice, close out remaining changed state-analysis claims against the
pinned delta and linked evidence before runtime/codegen and CLI/reporting. No
whole-class parity claim from green fixtures. Resolver re-audit remains deferred;
source/dependency pins, Set storage and regex discovery stay unchanged.
