# Grammar feature-flag views and consumers (queued)

Next after [programmatic registry edits](parameterized-registry-projections.md).
Follow [the required feature loop](../../AGENTS.md#required-feature-loop). Preserve
the deferred symbol lookup/validation scope and completed action-reference bounds.

## First actionable regression

Read the required/locations/no_stdlib accessors in pinned
`lrama/lib/lrama/grammar.rb`, native Grammar's `property?` declarations, directive
evaluation and CLI/generator consumers. Source exposes bare Boolean readers;
native currently exposes Crystal predicate readers such as `locations?`.

Add a source-backed regression reading `grammar.locations`, `required` and
`no_stdlib` before/after supported Boolean assignments. Confirm the missing bare
reader Red before implementation. Preserve existing native predicate/setter APIs
and keep constructor/dynamic truthiness domains explicit.

## Coherent scope and observable exits

Characterize default flags, source reader/setter returns, directive effects and
location inference during prepare. Integrate the shared state with existing
CLI library-loading/generation and generated location behavior; preserve native
Crystal syntax and source C/template boundaries. Do not broaden this into a
resolver selection audit or silently accept arbitrary Ruby truthiness values.

Red becomes Green; complete paired Boolean/directive/inference observations agree
in both frontends, and affected generated consumers execute in both lexer modes.
Run lint, both suites, inventory and relevant directive/declaration/runtime checks.
Record real commands, native bounds and exact scoped receipts for new claims.
Refresh parity and a concrete next phase, commit, pull/rebase/push and verify sync.
