# Rule identity and source-location lowering — complete

Baseline: ruby/lrama `v0.8.0-193-g6e5d75d9`,
`6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Current boundary

- RuleBuilder.lhs and Rule._lhs/_rhs now store Symbol::Id. Builder exposes
  lhs_location/lhs_alias_name; Rule exposes _lhs_location/_rhs_locations.
  Grammar normalizes/resolves these IDs using each occurrence's location.
- Symbol nodes lower to fresh value-equal Ids and their original token sites.
  Generated parameterized identities live in the existing Id cache; reused
  calls share the cached Id while retaining distinct parent RHS sites. The
  generated child's definition site is the original call site.
- Midrule identities have nil parent occurrence sites and nil generated LHS
  sites; empty generated RHS location arrays are retained. Inline expansion
  carries the parent's LHS identity, alias and location into each result.
- LHS reference aliases stay local to builders. They no longer become global
  Grammar::Symbol display aliases. Reference numbering still normalizes them
  to the LHS `$` reference, including after inline expansion.
- Synthetic accept/EOF identities have nil sites. Explicit starts retain the
  `%start` directive token location and line. Implicit starts retain the first
  builder's LHS site separately from its production line. Empty production
  lines no longer use the old lexer-line-minus-one approximation.
- Unknown Id lookup uses the supplied occurrence location and current upstream
  diagnostic text, including its trailing newline. Duplicate `%start` directives
  use the upstream set_start_nterm guard. No-rule normalization also has the
  upstream guard. The API name has one scoped Ameba naming exception because
  it is an upstream method, not a silent setter replacement.

Synthetic symbols now construct Ids directly. The old synthetic token/file/
location helpers are removed. Source tokens remain on RHS nodes and declaration/
lexer paths; there is one canonical rule identity representation and one resolver.

## Evidence

The first characterization specs failed because raw identities and location
fields were still token-based. Nine new examples cover LHS alias/site separation,
cache sharing and independent call sites, nil midrule sites, explicit/implicit
starts, literal identity equality with independent sites, inline aliases and
diagnostics. Earlier raw-token expectations now use Id.name with the same
name/reference assertions; original versions remain at host `50f240c`.

`make spec-lowering` compares all 21 [Ruby observations](rule-lowering/ruby.txt)
and [Crystal observations](rule-lowering/crystal.txt): raw Id kinds/names,
coordinates, production lines, object reuse, references and complete diagnostics.
The direct no-rules guard invokes the private upstream helper via `send`; it
is a normalization contract check, not a claim of identical empty-input parsing.

```bash
make lint
make test
make inventory
make build
make spec-lowering
make spec-actions
make spec-counter
make spec-identity
make spec-precedence
make spec-logos
make spec-alys
(cd lrama && GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 \
  PATH="$HOME/.local/share/mise/installs/ruby/latest/bin:$PATH" \
  bundle exec rspec spec/lrama/grammar/rule_builder_spec.rb spec/lrama/grammar_spec.rb)
```

Native/Logos suites pass 171 examples; lint covers 140 maintained files. Focused
upstream RSpec passes 30 examples. Reference/dependency pins and regex manifests
are unchanged. Scratch output is in temp/lowering; use RUBY to choose an oracle
interpreter. Existing action/declaration, Counter and Id/Type oracles also pass.

## Retained differences and intake evidence

The [initial Ruby](rule-lowering/intake-ruby.txt) and
[native probe](rule-lowering/intake-crystal.txt) record two diagnostic newline
mismatches (now fixed) and a pre-existing syntax mismatch for `%%\n%%\n`.
Ruby rejects the second delimiter during parsing; native at intake accepted the
empty rule section and failed at the no-rules normalization guard. This syntax
gap is now resolved by declaration evaluation work. The exact
[input and messages](rule-lowering/parser-empty-input.json) remain visible for
[declaration/parser work](declaration-evaluation.md). The current lowering oracle
checks the corresponding normalization guard directly instead of conflating
these different parser/normalization stages. No historical snapshot was erased.

Rule/RuleBuilder/Grammar aggregates remain partial. Native Rule keeps convenient
empty default arrays where upstream has nil/unset fields; full Rule equality and
rendering are not signed off here. Rule IDs remain checked Int32. Builder arrays
are mutable rather than frozen. A native builder lhs=(token) adapter converts at
the boundary and stores only Id/location/alias fields; no token is retained as
the LHS identity. The read-only start_symbol name convenience remains; parser
starts use the source-bearing set_start_nterm API. Broader declaration ordering,
resolver redeclarations and character semantics remain unaudited.

## Next active feature

[Declaration nodes and ordered evaluation](declaration-evaluation.md), including
the recorded empty-input syntax mismatch. Then audit remaining parser/resolver,
state/IELR, runtime/codegen and CLI/reporting behavior in the upgrade plan.
