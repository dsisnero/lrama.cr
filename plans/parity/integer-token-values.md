# Integer-token value contracts (complete)

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). The broader
[complete-port goal](port-completion.md) remains active after this phase.

## Red and Green

Recorded focused Reds cover: a located integer-valued constructor (native required
String), an omitted site, a wide BigInt value, lexical octal exposing String instead
of Integer, two numeric declaration diagnostics, and alias raw string kind during
lowering. Each was run before its behavior fix. The diagnostic test's initial wrong
exception namespace was corrected and the implementation reverted before recording
the real two-failure Red. Collector serializer/compiler/lint issues are not Reds.
All eleven focused specs pass, including unsigned primitive preservation and native
compatibility/guard assertions. Source lexer specs explicitly expect numeric 0;
the old native lexer expectations now match those source assertions.

## Representation and consumers

Integer construction stores canonical Int32/BigInt public values and permits nil or
actual locations. Both grammar lexers apply source Integer(digits) semantics before
constructing the token, including octal and invalid-digit rejection. Wide numeric
values are not rounded, truncated or stored as text. The native String/value adapter
retains its raw String, eager conversion and checked bounds for compatibility.
Native `value` remains a checked Int32 consumer of integer-valued tokens.

Base's checked native text_value reader supports text-only names, bindings and
declarations without stringifying numeric tokens. Numeric parser/lexer metadata
observes s_value directly. Symbol/code text remains text. Misplaced integers and
wrong/missing %expect arguments now use complete source diagnostics at the original
span. Quoted aliases preserve Str tokens and string Id kind instead of becoming
Ident during numeric-code lowering. Source/resolver selection policy is unchanged.

## Complete observations and execution

`make spec-integer-tokens` compares 59 complete observations in both frontends:
24 integer constructors across values/sites, two compatible raw String constructors,
nine full lexical sequences/errors, four declaration diagnostics, ten full numeric
preparation snapshots and ten LALR/IELR graphs. Values include signed, zero, Int32
edges, UInt64-sized and much larger integers. Payloads retain actual numeric JSON
values, class/text/site/display/equality fields, numeric declaration nodes, raw and
resolved rule metadata, symbol codes/aliases/tags, precedence and complete ordered
kernels/closures/transitions/reductions/lookaheads/defaults. The collector avoids a
JSON::Any Int64 round trip so large values remain actual integers in output.

Six actual CLI cases per frontend compare status, complete stdout/stderr and output
artifact existence/nonemptiness. Four source C parses and sixteen native parses
across both frontend/generated lexer modes cover decimal/octal/alias token codes
(value 14) and conflict expectation 1 (value 5). Generated language syntax differs;
text identity is not claimed. CLI/execution are separate from direct receipt counts.

## Explicit boundaries

Four complete source/native records are checked separately and excluded from the
shared 59: invalid negative lexer input has equal full diagnostics but source
Racc::ParseError versus native ParseError class names; wide token-code/%expect
fields and automatic code allocation succeed in the source model while native
Int32 consumers reject them explicitly. The old lexer-token native boundary fixture
is retained as history. Its current reader fixture records overflow at consumption
rather than the former String conversion failure; valid raw String metadata stays
unchanged. No boundary fields or class names are stripped or normalized.

The source's arbitrary dynamic constructor inputs, native String adapter domain,
Boolean metadata, freezing and wider grammar fields remain partial. A native
numeric token's text_value guard is an extension, not a source callable claim.
Six reviewed rows remain partial; no new ported completion is applied. General
expected-argument/declaration intake diagnostics are the next capability phase.

## Gates and next

All gates pass: lint 206 files and six audit helpers; default/Logos 1,437 examples
each; generated lexer, build and Alys. Existing token/terminal/declaration/quoting,
426 directive and 41 trivia observations pass, with generated consumers. Diagnostics
compare 106 complete library observations and 34 CLI workflows per frontend;
runtime replay passes 192 native parses and six source C hook-trace oracles.
Unchanged upstream lexer/Grammar/Parser RSpec passes 281 examples. Inventory validates
1,982 rows plus typed reconciliation/worklist, retaining the baseline 17 test-provider
report warnings. Verification/scoped eligibility pass all three 59-case checks,
without a ported transition. [Archived evidence](../receipts/integer-tokens/README.md).
Next: [shared declaration syntax errors](declaration-syntax-errors.md), starting with
bare declaration identifier rejection and continuing through argument/EOF consumers.
