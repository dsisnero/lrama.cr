# Rule value and display contracts — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Implemented contracts

Rule equality now requires the same runtime class and compares the source's
semantic fields: lhs, lhs_tag, rhs, token_code, position_in_original_rule_rhs,
nullable, precedence_sym and lineno. IDs, raw Id arrays, source locations and
original_rule are excluded. Tests cover every included/excluded field, nil and
unrelated objects, subclasses, RHS order/copies and distinct equal-value tokens.
The regex inventory does not discover operator methods; equality evidence stays
on the existing Rule aggregate rows rather than inventing a new manifest ID.

Native hashing uses the same fields. Tag/code tokens hash by runtime class and
text, since their equality does not use object identity. Ignored metadata and
original-rule cycles do not enter the hash. Native Hash/Set lookup by an equal
Rule works. State::Item keeps its existing rule-ID/position identity; differently
numbered equal Rules still produce different Items. The caller audit found direct
Rule equality in state reduction and counterexample paths, with Items separately
using IDs; full native and generated-program regressions remain green.

Empty display_name/display_name_without_action use `ε`, as source does;
as_comment retains `%empty` and symbol aliases. Nonempty displays preserve order,
first-set filtering and complete raw action text. Existing terminal-LHS validation
assertions now expect the source's epsilon spelling; their exact diagnostics
remain asserted, including multi-error ordering.

## Explicit native boundaries

Native constructors retain independent empty rhs/_rhs arrays instead of Ruby's
nil defaults. RuleBuilder/Grammar setup and direct native callers operate on
arrays; broad nilability changes would spread beyond this feature. Native
unresolved-LHS display fallback remains available and is asserted separately.
Shared probes use explicit resolved symbols/arrays. Int32 domains, diagrams,
C action translation and full Rule aggregate behavior remain outside signoff.

Ruby overloads == while retaining identity-based eql?/Hash behavior. The paired
Ruby adapter asserts that distinction independently; native Hash/Set deliberately
follow Crystal's ==/hash contract. Rules remain mutable, so compared fields must
remain stable while used as hash keys. This feature does not change token or Id
hash APIs globally or claim general collection parity.

## Verification

The initial 30 native specs failed 13 cases before the fix. The final 32 specs
cover equality/display fixtures plus native hashing, default arrays, Item identity
and traced empty/midrule productions. No old assertions were weakened.

`make spec-rule-values` compares 41 complete JSON observations against the pinned
Ruby source in both frontends: 23 equality cases, five direct display tuples,
three parsed rule collections, nine complete rule/explicit/action traces and one
terminal-LHS diagnostic. Source defaults and Hash identity are separately
asserted. Native specs cover the documented native differences. Scripts use
spec/support/rule_values.cr for fixture construction, with no spec runner import.
Scratch results stay under temp/rule-values/.

Closeout gates: lint (154 files), native/Logos suites (889 examples each), build,
regex inventory (1,294 declarations / 453 tests), all scoped oracles, generated
parser/lexer/parameter checks and Alys. Focused current upstream grammar and
rule/explicit/action trace RSpec passes 24 examples. Vendor/shard pins remain
unchanged; no regex-automata runtime allocation defect was demonstrated.

## Next area

Continue [resolver lookup and validation](resolver-lookup-validation.md), then
bitmap/Digraph/LALR/IELR state analysis in the upgrade plan's order. Broader
Rule query/diagram/C-translation rows remain unaudited; do not promote the class.
