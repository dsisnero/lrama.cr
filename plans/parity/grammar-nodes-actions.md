# RHS nodes and parameterized actions — complete

Baseline: ruby/lrama `v0.8.0-193-g6e5d75d9`,
`6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Implemented model and integration

`Grammar::Node::Base` exposes location/loc. RHS Symbol retains its source token,
wrapper alias and location; InstantiateRule retains name/args/alias/tag/location;
Action retains UserCode/alias/tag/location. Empty and Prec location/token wrappers
are present too. Crystal uses capitalized Value/Rhs aliases and an abstract
ValueNode between Base and the two value classes so union inference preserves
the common name/alias interface. These are native typing adaptations.

The existing parser, Binding, parameterized RHS/resolver, inline resolver and
RuleBuilder now exchange these nodes. The obsolete Lexer::Token::InstantiateRule
class and require were removed; there is one RHS model and one resolver.

- Binding preserves nested calls, aliases from parameter occurrences, actual
  argument source locations/tags, shared source tokens/argument arrays, and
  unbound-parameter identity. Name generation follows the current nested model.
- Rhs exposes action/resolve_action; resolve_user_code and its user_code property
  are removed. Resolution returns a fresh Action and fresh UserCode, preserves
  wrapper metadata and separate code location, rewrites cached reference names,
  and leaves source templates/references unchanged. Absent actions return nil.
- Parser aliases/tags belong to wrapper nodes instead of being written onto
  source RHS tokens. Explicit/nested/suffixed instantiation spans and aliases
  match the corresponding current parser productions. Parameterized action
  syntax has an alias but no trailing tag, as in the pinned grammar.
- RuleBuilder extracts the final Action on complete_input, tracks trailing
  precedence, numbers wrapper aliases, and marks referred Action code for midrule
  names. Ordinary symbol tokens are no longer marked by reference numbering.
- Inline expansion returns Action metadata and replaces individual reference
  spans in reverse order. `$1` no longer corrupts `$10`; location and typed
  references retain their intended indices and parent metadata.
- Actions after `%prec` are accepted as final actions; actions before trailing
  `%prec` lower as midrules, matching current upstream extraction rules. A red
  ordering regression caught the old parser rejection.
- `%empty` validation ignores Action nodes. A red regression caught the temporary
  failure of `%empty { action }` after actions moved into the RHS array.

## Evidence and superseded expectations

Native specs pass 162 examples, including action/code location separation,
nested substitution, retained metadata and templates, numeric/typed inline
references, named/tagged midrules, forward-reference errors and explicit-empty
productions with actions. The first metadata specs failed with missing Node
classes. Separate red checks reproduced plain-symbol marker drift and explicit
empty/action validation during migration.

Old token-wrapper and resolve_user_code tests now target the corresponding node
and resolve_action APIs, retaining their name/argument/reference assertions.
The two old plain-symbol referred=true assertions were replaced with unmarked
assertions because current upstream RuleBuilder#mark_rhs_node_referred marks
Action code only. The original specs are recoverable at host `da1ef99`; this is
an oracle-driven contract replacement, not weaker behavior assertions.

`make spec-actions` compares all 26 [action observations](actions/ruby.txt) with
[Crystal output](actions/crystal.txt), including nested parser source spans,
aliases and empty productions. It also compares the entire 23-line declaration
probe: [Ruby](actions/declaration-ruby.txt) and
[Crystal](actions/declaration-crystal.txt) now agree without filtering keys.
Agreement covers these observations, not all grammar/state semantics.

```bash
make lint
make test
make inventory
make build
make spec-actions
make spec-counter
make spec-identity
make spec-precedence
make spec-logos
make spec-alys
(cd lrama && GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 \
  PATH="$HOME/.local/share/mise/installs/ruby/latest/bin:$PATH" \
  bundle exec rspec spec/lrama/grammar/rule_builder_spec.rb)
```

Lint covers 139 maintained files; focused upstream RuleBuilder RSpec passes 17
examples. The reference/dependency pins and regex scope are unchanged. Scratch
output lives in temp/actions; set RUBY for a different oracle interpreter.

## Explicit boundary and remaining work

RuleBuilder's LHS and final Rule._lhs/_rhs still use native source tokens. The
current RHS nodes lower to that existing rule/state boundary; replacing it with
Symbol::Id and separate source-location fields is the next coherent feature.
The generated-rule cache also still stores tokens. This boundary is visible in
partial RuleBuilder/resolver inventory rows, not hidden by probe agreement.

Native RuleBuilder retains add_rhs(token) and user_code getter/setter adapters
for existing callers. They translate into nodes rather than storing another
model. LHS aliases/locations remain on the old LHS token until that boundary
moves. Native arrays are not frozen on complete_input. General RuleBuilder,
parser, inline/Unicode-reference contexts and resolver semantics are not signed
off by this scoped metadata work. Node metadata and typed Binding/Rhs contracts
have their own evidence; aggregate frontend claims remain partial/unaudited.

## Next active feature

[Rule identity and source-location lowering](rule-lowering.md), followed by
broader declaration nodes/parser/resolver behavior, state/IELR, runtime/codegen,
and CLI/reporting in the upgrade plan. Native Ruby discovery remains separate.
