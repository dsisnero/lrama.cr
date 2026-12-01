# Rule identity and source-location lowering — next active feature

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
RHS/action nodes now flow through the existing frontend. Their final lowering
still targets source tokens, while upstream RuleBuilder/Rule use Symbol::Id.

## Boundary to replace

- Native RuleBuilder.lhs is a lexer token; upstream exposes lhs Id,
  lhs_location and lhs_alias_name separately.
- Native Rule._lhs/_rhs store tokens. Upstream stores Symbol::Id and separate
  _lhs_location/_rhs_locations, including nil sites for generated midrules.
- Native parameterized Resolver.created_lhs_list stores tokens; upstream stores
  Id values. Preserve reuse and actual call-site locations independently.
- Native Grammar collects/resolves raw rule tokens and diagnoses nonterminals
  through the resolver's location map. Adapt these existing paths, not a second
  symbol resolver. Preserve the checked Counter rule-ID adapter.

## Ordered work

1. Read current RuleBuilder, Rule, Grammar normalization/collect_symbols and
   Parameterized::Resolver sources/specs beside the native counterparts. Trace
   every raw _lhs/_rhs use, generated-rule cache use, alias and location consumer.
2. Characterize raw Id equality and per-occurrence source locations, LHS alias
   references, literal symbols, reused parameterized calls, synthetic accept/EOF
   sites and nil midrule sites before implementation.
3. Replace the boundary coherently through parser LHS creation, builders, cache,
   Rule and Grammar resolution. Keep original source tokens only in node fields
   and declaration/lexer paths that still need them. Avoid shadow token/Id models.
4. Port upstream/equivalent regressions for diagnostics and generated rules.
   Keep action wrapper metadata, Reference sharing, source spans, forward errors,
   empty actions, inline reference rewriting and large Counter/midrule tests.
5. Update only evidence-backed Rule/RuleBuilder/Grammar inventory rows. Full
   RuleBuilder/parser parity, array freezing and declaration-node migration
   remain separately visible until actually verified.

## Gates and following areas

Run lint/test/inventory/build, spec-actions (including the unfiltered declaration
probe), spec-counter, spec-identity, spec-precedence, Logos/generated lexers and
Alys; run focused current upstream specs. Refresh the main handoff and commit
before starting further work. Keep the current pin and regex vocabulary.

Then migrate declaration nodes/evaluation and audit remaining parser/resolver
behavior (redeclarations, character codes, precedence sorting/freezing), followed
by state/IELR and output areas in the upgrade plan.
