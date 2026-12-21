# Integer-token contracts and consumer evidence

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). The complete-port goal remains active.

The six `red-*.txt` files record intended constructor value/site/wide failures,
lexical value failure, two diagnostic failures and alias string-kind failure.
The staged `green-*.txt` files and `green.txt` retain passing focused results;
the final command is `crystal spec spec/integer_tokens_spec.cr` (eleven cases).
The diagnostic exception namespace was corrected and behavior reverted before
recording the real Red. Collector/JSON/compiler/lint issues are not feature Reds.

`verify.json` records 59 collected/executed/passed complete observations for each
of source/default native/Logos. Counts cover 24 integer constructors, two preserved
String constructors, nine lexical sequences/errors, four full diagnostics, ten
preparation snapshots and ten graphs. Every complete row is compared to the
pinned source oracle before counts are reported. Large numbers remain numeric
JSON values without a JSON::Any Int64 round trip. `effective-config.json` captures
tools, source/dependency/implementation closure, fixtures and policy inputs.
`check.json` records eligibility, without applying a ported completion. Six reviewed
rows remain partial.

Four complete exception/range records are checked against separate source/native
fixtures, excluded from shared counts. Negative lexer input has matching full
messages but Racc::ParseError versus native ParseError names; wide grammar fields
and automatic allocation retain explicit native checked-range boundaries. No class
names or fields are stripped. The original lexer-token native boundary fixture
is historical; the current integer-reader fixture records consumption overflow
instead of its prior conversion failure, preserving valid String metadata.

`generated-execution.json` retains four source C / sixteen native parses and six
real CLI outcomes per frontend with complete stdout/stderr/status/artifact checks.
Language-specific generated text is not equated. Execution and CLI cases are
separate from receipt counts. `gates.json` records actual gate results and the
existing inventory provider warning; `reconciliation.json` retains native callable
identities and source-only Ruby owner limits. Archived receipts retain original
project identity; fresh stores must reverify.

[Scope, boundaries and next phase](../../parity/integer-token-values.md).
