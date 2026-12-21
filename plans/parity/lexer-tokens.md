# Lexer-token public contracts (complete)

Completed 2026-12-20 against `ruby/lrama v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Source and dependency pins
are unchanged. Resolver selection and action-reference scanning were not reopened.

## Integrated behavior

- Base supplies `loc` as the identical stored Location and delegates all six
  line/column readers. Tokens now implement Crystal's `to_s(io)` protocol, so
  direct display, interpolation and IO insertion all retain source text/location.
- String-valued Base, Ident, Tag, Str, Char, Empty, Token and UserCode retain their
  token class, text, metadata, location identity and class-sensitive value equality.
  Setting `referred` does not disturb errors. UserCode tag assignment/clearing
  preserves the supplied tag object; previous reference-cache evidence remains.
- Tag member slicing agrees for valid, empty, one/two-character, malformed and
  Unicode strings. Empty text raises `Unexpected Tag format ()`; one character
  yields an empty member. This method does not depend on a Location.
- Char validation retains the public errors array and appends on every call;
  it never clears previous errors. ASCII returns nil; non-ASCII returns the same
  errors array. Base validation returns true. Located invalid references retain
  complete source messages, multiline spans and Unicode character offsets.
- Integer tokens convert eagerly before the lexer returns them. The source
  `Integer(digits)` convention interprets leading zero as octal: `%token A 0012`
  now assigns code 10, and `010` assigns 8. Invalid octal digits such as `08`/`09`
  raise immediately in both lexer paths with the exact source message, including
  `%expect` consumers. Native `s_value` continues to expose the original String.

## Evidence and completion scope

`make spec-lexer-tokens` compares every field of 67 complete direct/consumer
observations from the pinned Ruby library with each native grammar frontend.
The [fixtures](../../spec/fixtures/lexer_tokens/cases.json), independent collectors
([Ruby](../../scripts/audit/lexer_tokens.rb), [Crystal](../../scripts/audit/lexer_tokens.cr))
and committed [oracle](../../spec/fixtures/lexer_tokens/oracle.jsonl) cover all eight
String token classes, repeated values, metadata/equality, malformed tags, mutable
validation arrays, complete invalid-reference errors and actual parser/evaluator
success/failure results. No errors or span fields are removed from comparisons.

Three additional complete observations assert explicit differences against
separate [source](../../spec/fixtures/lexer_tokens/source-boundaries.jsonl) and
[native](../../spec/fixtures/lexer_tokens/native-boundaries.jsonl) expectations:
Int32 allocation overflow, integer-conversion overflow, and raw integer/referred
metadata. These are boundaries, not paired equality claims. Receipt collectors
execute and assert all 70 observations, including the boundary outputs.

Six [native API specs](../../spec/lexer/token/contracts_spec.cr) additionally cover
IO insertion/direct IO calls, alias identity, native integer/Boolean and alias-name
helpers, eager malformed/overflow rejection, tag slicing and errors-array identity.

The [workflow](../tokens-workflow.json) fingerprints source/native/dependency
files, collectors, native specs, integration script, all fixtures and configuration.
The [receipt archive](../receipts/lexer-tokens/README.md) records real verification,
completion preview/application and reassessment. `Tag#member` is completed for its
String member/empty-input diagnostic contract; unlocated construction is irrelevant
to this method. Twenty-two API/class rows were reviewed; the other twenty-one
remain partial. Automatic qualified Ruby owner mapping remains a tooling boundary;
the selected native member entity was reviewed directly in real reconciliation.

Shared gates pass: lint 195 files; default and Logos suites 1,367 examples each;
build, Alys, SQLite inventory and worklist. All 90 unchanged upstream lexer and
UserCode examples pass. Ordered declarations, 20 root-projection observations,
61 string/tag observations and their generated escaped-alias execution pass.
The generated Logos lexer also passes its integrated checks.

## Explicit native boundaries and migration

Tokens require a Location and String, whereas source construction can omit location
and Int carries an Integer. Raw native integer text/display is retained (`0012`),
while the source lexer stores/displays its numeric value (`10`). Native `value`
provides the converted Int32 number; wider source integer/allocation domains stay
partial. Invalid integer digits now fail during token construction/lexing rather
than a later value read. These changes follow source grammar interpretation.

Native `referred?` starts false; source `referred` starts nil. Native alias-name
matching is an extension. Native String immutability replaces Ruby input freezing;
token hashing keeps the existing native object convention, and source runtime
exception classes are represented by native exceptions with matching scoped
messages. These differences keep Base/constructor/leaf classes partial. Native
integer syntax outside lexer-produced digit strings is not a source API claim.
Broader constructor/type/reflection, mutable object and source C-language contracts
remain partial; existing action-reference evidence and native syntax bounds stand.

Next: declaration code projections and their consumers (printer, destructor and
error-token wrappers); preserve existing resolver lookup/selection evidence.

## Subsequent integer-value resolution

The [integer-token phase](integer-token-values.md) adds numeric-valued construction
and lexing, including large integers. The native raw String/value adapter remains.
Current range consumers use the separate integer-reader boundary fixture; the
original native fixture and archived receipts retain their prior observations.
Locationless construction was expanded by the synthetic-tag and Empty phases.
