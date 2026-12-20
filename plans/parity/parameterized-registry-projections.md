# Programmatic parameterized registry edits (queued)

Next after [parameterized rule contracts](parameterized-rule-contracts.md). Follow
[the required feature loop](../../AGENTS.md#required-feature-loop). This scope is
registry ownership/lifecycle, not the deferred symbol lookup/validation re-audit.

## First actionable Red and source evidence

Read the root `parameterized_rules`, `add_parameterized_rule` and
`prepend_parameterized_rules` methods in pinned `lrama/lib/lrama/grammar.rb`, plus
the corresponding native methods. Source reads the resolver's current rules array;
native Grammar keeps a separate `@parameterized_rules` array.

Add a source-backed regression replacing `grammar.parameterized_resolver.rules`
with a typed replacement array before prepare. Assert that root
`parameterized_rules` is that same array and that root append/prepend helpers
return/share the current registry as source does. Confirm the stale-root-array Red
before implementation. Keep native constructor compatibility and imported historical
claims explicit; do not infer broad resolver parity from array identity.

## Coherent integration and exit checks

Canonical registry views must support programmatic ordinary/inline rule injection
and replacement before lowering, including prepended library-style rules. Compare
complete snapshots, helper returns, ordering and existing selection/cache outcomes
with source. Preserve current lookup priorities and reference/action isolation;
characterize lifecycle boundaries rather than silently adding cache invalidation.

Red must become Green; programmatically supplied definitions must lower and execute
in both frontends/generated-lexer modes. Run lint, both suites, inventory and
relevant constructor/declaration/lowering/runtime checks. Record scoped evidence,
native bounds and exact receipts for new claims. Update parity and a concrete next
phase, commit the whole feature, pull/rebase/push and verify clean sync.
