# Raw-string/chunk/reference lexer qualification

Implementation is on isolated main-based `chore/vendor-main-update`. Normative
source is `15a5a018d11f59d04503b7591ce716d35f2bb565`; ordinary vendor and ledger
remain pinned to `6e5d75d9679195e0973e87b7d0736da0dfb6549c`. This is bounded
lexer qualification, not whole-port completion or an applied vendor migration.

## Model and implementation

`Lexer#capture_code_fragment` recognizes the frozen source's `R"delimiter(...)delimiter"`
pattern atomically, with a delimiter of zero through sixteen characters excluding
whitespace, parentheses and backslash. Plain chunks stop before `R`; a failed raw
match still consumes ordinary text one character at a time. Embedded quotes,
braces, comment markers and prologue delimiters cannot terminate a valid raw
literal. Existing character-coordinate bookkeeping processes the captured fragment;
the observer separately compares byte cursor positions for Unicode input.

Native Crystal interpolation, hash comments and embedded `%lexer` literal/regex
syntax remain supported. The embedded lexer DSL bypasses raw-string recognition.
The implementation retains the native scalar scanner: it does not import the
source's C-only bulk-chunk regexes or claim their performance characteristics.
Opaque C++ text capture does not make that text executable by the Crystal backend.

Source navigation reviewed `lib/lrama/lexer.rb` (`C_COMMENTS_AND_RAW_STRING`,
`C_STRING`, chunk patterns, `lex_c_code_slow` and epilogue fast/slow paths), source
`spec/lrama/lexer_spec.rb`, and both source/native `Lexer::Token::UserCode` scanners.
The source observer checks the exact frozen HEAD and executes that source.

## Red and Green

[Fresh baseline](baseline.json): root preflight/lint/default pass; root inventory
retains its recorded store/export mismatch. Isolated candidate preflight/lint/default
and inventory pass (1,982 rows, 17 known provider warnings). All Crystal builds
run sequentially with the root absolute `.crystal-cache` and
`TMPDIR=temp/vendor-update-logs/tmp`.

- `crystal spec spec/vendor_lexer_spec.cr` initially ran three examples: two body
  truncation failures and one `Unterminated comment` error caused by text inside
  a raw epilogue. [Red](red.txt). This is behavioral failure, not a setup failure.
- The unchanged three assertions pass after the repair: [initial Green](green.txt).
- Expanded normal coverage: 98 examples, no failures/errors/pending:
  [expanded Green](expanded-green.txt). Each compares the entire source observation,
  including token kind/text/span, byte and character cursor, full reference fields,
  following tokens/spans, and error messages. There are 30 action, 30 prologue and 38 epilogue
  cases: empty/16/17-character delimiters, malformed/unterminated fallback, raw
  prefixes, adjacent literals, nested braces, escaped text, C comments and continued
  lines, CRLF, Unicode, final-newline/EOF and unterminated-comment paths.
- `make spec-vendor-lexer` regenerates the actual source records, checks the committed
  oracle and compares default and actual Logos frontends. [Snapshots](observations.jsonl)
  and [hashes](snapshot-hashes.json). The source input corpus and observer are maintained
  in `spec/fixtures/vendor/lexer` and `scripts/audit/vendor_lexer.{rb,cr}`.

## Reference and language boundaries

Capture and reference selection are separate contracts. The frozen source's reference
scanner skips ordinary quoted literals; it does **not** implement C++ raw-string
semantics. Without embedded quotes, raw literal reference text is excluded and
outside references are selected. With embedded quotes it can select references
inside the raw body and omit references after it. The paired `raw reference text`
and `raw embedded quote refs` cases retain these exact observations. For example,
`R"x(" $1 @2) x )x"; $$ = $1;` selects the inner `$1`/`@2` in both implementations.
No assertion silently substitutes ideal raw-reference semantics for actual source
behavior. UserCode production behavior is unchanged.

The latest source also rejects unescaped newlines/unterminated C double-quoted
strings in actions. Native Crystal multiline strings and interpolation/hash-comment
extensions retain their existing controls; this intake does not replace their
semantics with C-only diagnostics. Arbitrary malformed action diagnostics and raw
strings containing Crystal interpolation remain outside the paired common domain.
The 98 observations do not prove equivalence for every string or parser grammar.

## Integration and remaining work

All 21 final commands pass: lint 243, default/actual Logos 1,864 each,
inventory 1,982 (17 known provider warnings), build and integration. Results are
recorded in [gates.json](gates.json), with output in
[gate-output.txt](gate-output.txt). Existing body/reference/directive/trivia/string
assertions remain intact. Generated protected/interpolated programs, both frontends,
CLI/parameter lifecycle, typed semantic/CST values, inline/stdlib and unit-policy
consumers are required alongside the normal suites, inventory and build.

The full 4,052-row vendor proposal remains unapplied. Next: regenerate/review the
418 changed, 257 retired and 2,327 added identities and all 334 stale claims, with
these lexer/reference/native-language boundaries carried into decisions. Use real
Porting revision-checked migration/export in the isolated store; reverify affected
claims and qualify main before main → core → ergonomics merges. E2 remains paused.

## Ergonomics handoff refresh

Implementation and source/native qualification live only on isolated main-based
`chore/vendor-main-update` checkpoint `8c092642064138a34dcdd7df8bbaf750041f6ec3`. Commands and source paths
above refer to `temp/vendor-main-update`. This ergonomics commit mirrors documentation
and evidence only. Main/core/vendor pins, ledger export, shared root store and original
stash remain unchanged. [Root gates](root-gates.json) preserve the recorded store/export
mismatch; root lint/default/preflight pass.
