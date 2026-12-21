# Locationless synthetic tag evidence

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

`red-constructor.txt` records Tag.new requiring a location. Optional Base storage
made that case Green (`green-constructor.txt`). The added reference-tag nil-site
case then failed (`red-reference.txt`); constructing the synthetic tag without the
action site made both pass (`green-reference.txt`). `green.txt` retains five focused
specs passing. Command: `crystal spec spec/synthetic_tags_spec.cr`. Collector setup,
compiler adaptations and style corrections are not feature Reds.

`verify.json` records 41 collected/executed/passed complete observations for each of
source/default native/Logos, comparing every JSON row to the pinned source oracle.
Counts cover twelve constructors, eight reference scans, four PrinterCode cases,
one located diagnostic, eight full lowered grammars and eight LALR/IELR graphs.
Each case retains all declared fields; assertions and fields are not counted as
extra cases. `effective-config.json` binds tools, dependency sources, implementation,
fixtures, collectors and policy. `check.json` records scoped eligibility without
applying a complete transition. Fourteen reviewed rows remain partial.

`generated-execution.json` records four source C and sixteen native parses across
both frontend/generated lexer modes with complete stdout: ordinary 14,
parameterized 24, inline/midrule 16. Execution is separate from receipt counts.
`gates.json` records shared and affected consumer gates and the existing inventory
provider warning. Current type-registry integration checks its two complete
prepared-midrule snapshots against the source fixture; original native fixtures
and receipts remain unchanged as historical evidence.

Locationless native coordinate/invalid-reference operations raise an explicit
missing-location exception; source raises NoMethodError. This exception domain,
subclass-specific constructors, freezing/dynamic/wider numeric inputs and broader
APIs remain outside the shared claim. Located diagnostics are compared in full.
`reconciliation.json` retains actual native declarations and source-only Ruby
owner mapping limits. Archived receipts retain their original project identity;
fresh stores must reverify. [Scope and next](../../parity/synthetic-tag-locations.md).
