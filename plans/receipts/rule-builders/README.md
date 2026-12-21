# Rule-builder registry evidence

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

`red-identity.txt` records the missing `rule_builders=` compiler failure from
`crystal spec spec/rule_builder_registry_spec.cr`. The typed property made both
initial identity/clear-and-append cases pass (`green-identity.txt`); `green.txt`
records all six focused cases passing. Collector setup and lint corrections are
not contract Reds. No assertions were weakened.

`verify.json` records 39 collected/executed/passed complete observations each for
source, default native and compiled Logos. Every collector compares complete
JSON rows to the pinned Ruby oracle before reporting counts. Five direct cases,
sixteen full preparation snapshots, sixteen LALR/IELR graphs and two empty errors
are counted once per check; individual fields and assertions are not inflated.
`effective-config.json` binds tools, dependency sources, collectors, fixtures,
implementation and policy inputs. `check.json` records scoped eligibility;
**no complete transition is applied**. Seven reviewed rows remain partial.

`generated-execution.json` records four source C parses and sixteen native parses
across both frontend/generated lexer modes, with full stdout and exit status.
Selection yields 12; factory RHS/action composition yields 3; inline and
parameterized preparation each yield 14. Execution is separate from receipt counts.
`gates.json` records actual gate summaries and the unchanged discovery warning.

`reconciliation.json` preserves real native declaration identities and source-only
Ruby mapping limits. Bare accessors have no standalone discovered callable IDs.
No automatic qualified-owner matching or Ruby runtime coverage is inferred.
Archived receipts retain their original project identity; fresh stores must reverify.
See [completed scope, boundaries and next](../../parity/rule-builder-registry.md).
