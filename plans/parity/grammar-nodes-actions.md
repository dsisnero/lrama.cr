# Grammar nodes and actions — next active area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Precedence, Symbol::Id/nullable Type and Counter contracts are complete. The
frontend still uses the older token-based RHS/action model.

## First feature: current RHS and parameterized action model

Read current upstream `grammar/node/base.rb`, `grammar/node/rule_rhs/`,
`grammar/binding.rb`, `grammar/parameterized/rhs.rb`, RuleBuilder and parser
consumers alongside their closest specs. Native equivalents already exist in
`grammar/binding.cr`, `grammar/parameterized/rhs.cr`, `grammar/rule_builder.cr`,
`grammar/inline/`, lexer token wrappers and grammar parser/declaration structs.
Audit and adapt these paths; do not install a second resolver or parallel parser.

1. Characterize Node::RuleRhs::Symbol, InstantiateRule and Action metadata and
   Binding substitution/alias behavior against the pinned Ruby source. Inspect
   actual callers before fixing the migration boundary and retiring token wrappers.
2. Replace the old model coherently through parameterized/inline rule expansion,
   RuleBuilder and parser consumers. Preserve source tokens/locations, action
   aliases/tags, shared Reference mutations, precedence and declaration order.
3. Rhs#resolve_action returns a new Action wrapper containing resolved UserCode,
   original alias/tag and wrapper location. The code location is retained too.
   Native resolve_user_code currently returns only UserCode; a method alias would
   hide the remaining contract gap. Preserve original actions while rewriting
   references on the resolved copy, including nested argument bindings.
4. Port upstream/equivalent tests first for absent actions, metadata retention,
   reference rewriting, nested rules, aliases, forward references and midrules.
   Keep the new checked rule-ID adapter and arbitrary-size midrule names passing.
5. Update the partial resolve_action row and reviewed Node/Binding rows from
   actual evidence. Do not promote the whole parser or RuleBuilder from one
   successful action-resolution probe. Stage further declaration-node work as
   separate coherent features after this one is committed.

## Gates and handoff

Run `make lint`, `make test`, `make inventory`, `make build`, `make spec-counter`,
`make spec-identity`, `make spec-precedence`, `make spec-logos`, and `make spec-alys`,
plus focused current upstream specs. Check complete paired declaration outputs;
the action API is now their only capability difference. Preserve all historical
probe snapshots. Refresh this page and the main Where we are block, then commit
and sync before the next feature.

Following areas: broader declaration/parser and resolver behavior (including
redeclarations, character codes and precedence sorting/freezing), state/IELR
analysis, then runtime/codegen and CLI/reporting in the upgrade plan. Regex
inventory remains authoritative until native discovery/reconciliation is repaired.
