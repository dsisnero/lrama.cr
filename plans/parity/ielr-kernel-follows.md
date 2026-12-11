# IELR kernel-follow membership — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Previous: [completed State Item contract](state-item-contract.md).

## Scope

Native `compute_follow_kernel_items`, `compute_goto_bitmaps` and
`compute_goto_internal_relation` already implement the source algorithm, but their
ledger rows remain unaudited. Source materializes identity-keyed Item/Bool maps;
native code uses rule-ID/position value keys. Audit that explicit boundary and the
complete membership relation before declaring this phase complete. This is not a
request to replace the existing state engine or value Struct.

## Ordered next work

1. Run AGENTS.md's resume gates; read the three source/native methods, native
   `State#internal_dependencies` and source/native successor dependencies. Use
   existing transition/origin evidence for already completed cache behavior.
2. Characterize every kernel's boolean membership, including false entries,
   nullable suffixes, empty/recursive rules, several goto symbols, more than 128
   kernels, and equal-looking Items with different rule IDs. Compare complete
   ordered base bitmaps, internal edges and final membership maps with Ruby.
3. Test input Set ownership and the source identity/native value-key boundary.
   Fix concrete gaps; if the existing algorithm already agrees, retain it and
   record scoped evidence instead of adding parallel representations. Source
   integer bitmaps versus native Sets and numeric limits stay explicit.
4. Cover successor-dependency selection/order and inspect caching only where the
   current evidence does not already establish it. Keep source checkouts unchanged.
5. Retain Item, aggregation, follow-bitmaps, materialization, origins, annotations,
   transitions and conflicts paired gates. Run lint, test, inventory, build,
   spec-logos and spec-alys; update ledger/main plan, commit, pull/rebase and push.

After this slice, finish remaining changed state-analysis contracts in the
[upstream upgrade order](upstream-upgrade.md#ordered-subsequent-areas), then
runtime/codegen and CLI/reporting. Resolver re-audit remains deferred. No runtime
or allocation claim without measurement; retain Set storage and dependency pins.
