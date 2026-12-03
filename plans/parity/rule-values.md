# Rule value and display contracts — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Resume AGENTS.md gates before beginning a separate atomic feature.

## Source-backed intake

Read lrama/lib/lrama/grammar/rule.rb and src/lrama/grammar/rule.cr alongside
spec/grammar_rule_lowering_spec.cr, spec/reporter_rules_spec.cr and
lrama/spec/lrama/trace/rules_spec.rb. The raw Rule Id/location lowering feature is
complete; this is the remaining Rule value/API boundary.

Inspection shows source Rule#== compares semantic fields while native Rule still
inherits reference equality. Source display_name and display_name_without_action
use `ε` for empty RHS; native uses `%empty`. Source as_comment intentionally uses
`%empty`, so changing every empty-rule representation would be incorrect.
Source default RHS arrays are nil, while native arrays are empty. These are
inspection findings, not completed runtime evidence or approved API changes.

## Ordered work

1. Create paired characterizations for equal/distinct rules, each equality field,
   unrelated objects, subclass behavior, empty/nonempty displays, first-set-based
   action filtering and comments. Inspect callers and existing native assertions
   before choosing equality/hash and default-array behavior.
2. Preserve source raw Id/location evidence and native generated-program behavior.
   Explicitly decide whether native constructor defaults remain a documented
   divergence; avoid broad nilability changes without a caller audit.
3. Port source tests/equivalent cases, fix supported semantic differences and
   verify generated/reporting consumers. Document any intentional native output
   choices instead of weakening oracle assertions.
4. Run required gates and scoped oracles; update inventory and handoff, commit
   and sync. Continue resolver/collection audits, then bitmap/Digraph/LALR/IELR
   work in the upgrade plan. Keep vendor pins unchanged.
