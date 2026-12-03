# Quoted aliases and tag paths — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Implemented boundary

Default and Logos grammar lexers now accept the pinned string and tag syntax.
Strings retain the entire raw spelling, including escaped quotes/backslashes;
unterminated strings, literal newlines and escaped literal newlines reject.
Backslash-letter sequences remain raw token payloads, not decoded character
codes. Empty strings and adjacent quoted tokens retain their source spans.

Tags require a letter/underscore first segment and allow dot/arrow member paths,
with the same segment rules after each separator. Unsupported/default tags,
numeric first characters, malformed paths and whitespace reject as upstream
lexer errors. Tag#member retains the raw inner path.

Typed action-reference scanning now uses the same TAG_PATTERN as the default
lexer. REFERENCE_PATTERN is a constant compiled once, preserving the existing
reference cache and capture numbering rather than constructing a regex per
reference. Logos requires a compile-time literal pattern; its equivalent string/
tag literals are covered by the same source oracle. No extra lexer or resolver
was introduced. Alias lookup through prepare still uses raw string identity.

## Characterization and verification

`make spec-strings` runs scripts/audit/lexer_strings_tags.{rb,cr} against the shared
spec/fixtures/lexer_strings_tags/cases.json. All 61 complete observations agree
with Ruby in both frontends, without filtering output:

- 40 lexical cases: string escapes, empty/adjacent tokens, control characters,
  malformed strings, valid/invalid tag paths and errors after earlier tokens.
  Snapshots include kind, raw value, full ASCII-domain span, member and exact
  diagnostics, preserving tokens emitted before a failure.
- Sixteen parsed grammars cover escaped alias identity and tagged rule/action
  binding through prepare/validate, including each supported member-path form.
- Five direct UserCode cases cover typed positional/LHS/named/bracketed refs,
  invalid tag paths, ordinary/index/location references, block comments and
  retained reference-array identity. All reference fields/spans are compared.

The escaped_alias.y fixture is generated through both grammar frontends; emitted
Crystal source agrees exactly. The generated parser compiles and executes its
escaped-alias rule using a minimal token provider, verifying action value and
successful parse. It does not claim custom native lexer-action syntax or C
union/pointer field code generation.

At host 78c96ad, 43 focused specs produced seven failures and eight errors.
Initial oracle differences were 25/61 for the default frontend and 20/61 for
Logos. All 43 now pass. Scratch intake/current reports and generated code live
under temp/lexer-strings-tags; existing expectations were not weakened.

Closeout gates: lint (148 files), native/Logos specs (303 examples each), build,
inventory (1,294 declarations / 453 tests; regex), all existing scoped oracles,
generated param programs, generated lexer contracts and Alys. Relevant upstream
lexer/UserCode/parser RSpec passes 273 examples with mise Ruby 4.0.10. Reference
and shard pins are unchanged; no regex-automata runtime allocation issue surfaced.

## Retained boundaries and next feature

This is scoped lexical/typed-reference evidence, not whole Lexer/UserCode parity.
Wider Unicode column conventions, direct invalid/unlocated token constructors,
Ruby arbitrary-object/numeric domains and C code-generation semantics remain
partial. Tags in action references retain native located-token projections.

Source UserCode also excludes references inside ordinary quoted literals and
line comments. The completed action-reference feature now excludes them, while native Crystal
interpolation retains references inside interpolation expressions.
The direct reference corpus above characterizes unquoted typed references and
block comments; it does not itself sign off literal/comment exclusion. The completed
[action reference quoting](action-reference-quoting.md) feature records that
boundary and preserves the generated-param fixtures' interpolation behavior.
