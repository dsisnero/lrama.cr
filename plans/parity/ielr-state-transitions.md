# IELR transitions and caches — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Use the existing native state engine and port current source behavior directly.
The [conflict feature](state-conflicts.md) is complete; do not re-audit it.

## Ordered implementation

1. Port `State#transitions_by_symbol_number` and use symbol numbers, not token
   codes, for lookup. Upstream `state_spec.rb` covers terminals/nonterminals
   sharing token codes and cache invalidation after transition replacement.
2. Update cached transitions in place, preserving live traversal order. The source
   tests replace a transition during iteration and update it again through a stale
   handle. Match current symbol identity, retain one live transition and transfer
   follow-kernel/always-follow metadata. Preserve native goto-follow metadata too.
3. Port source state lookup consumers and relevant closure cache invalidation;
   avoid a second parallel transition model. Retain source invalid-input behavior
   where supported and document any native typed-domain differences.
4. Keep the new conflict counts, selected actions, `%expect`, all 42 paired
   snapshots, and final-IELR CLI gating passing. Run native and required gates,
   refresh the ledger/main plan and commit this feature before starting another.

Then continue contribution-path identity and annotation propagation: current source
retains distinct incoming matrices instead of unioning different paths. Use its
existing tests as the contract, preserving the native representation until a
behavior change requires it. Runtime and correctness take priority over memory.
