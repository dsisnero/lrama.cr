# Action-body literal and comment lexing — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Implemented boundary

Lexer#lex_c_code now captures complete protected fragments before considering
terminators: escaped double/character literals, block comments and line comments
with LF/CRLF continuations. Braces and `%}` inside those fragments remain payload.
Nested ordinary braces still terminate only at the outer delimiter. Unterminated
block comments and missing delimiters report source-backed errors; absent end
mode fails immediately rather than scanning unrelated input.

Protected fragments update both line count and the head of the final line.
ASCII-domain spans and multibyte prefixes before a newline agree with source.
EOF mode retains the source's boundary behavior: one final newline is normally
excluded, but a continued line-comment fragment can consume and retain that
newline atomically. Literal end-marker checks replace dynamic regex construction
inside the loop for the parser's fixed modes (`}`, `%}`, EOF).

Native Crystal hash comments and interpolation are explicit extensions. Capture
protects braces in hash comments, nested interpolation expressions and their
quoted/hash contents. Ordinary strings use whole fragments; interpolation uses
recursive capture in the same scanner/builder, with every path advancing or
raising. This does not add a second retained body or lexer.

## Embedded lexer DSL boundary

The first protected-fragment implementation exposed a shared-path interaction:
`%lexer` has slash regexes and literal strings, not Crystal expressions. Three
additional tests errored for hash regexes, literal braces and interpolation-looking
strings. GrammarParser now scopes/restores a lexer-spec-body flag around that
capture, including error exits. Regex literals protect their own contents;
`"#{literal"` stays a literal pattern. Four native DSL regression cases cover
hashes, closing braces, repetition braces and literal interpolation markers.

## Characterization and verification

`make spec-bodies` runs scripts/audit/action_body_lexing.{rb,cr} and compares all
38 shared observations in both grammar frontends without filtering. Snapshots
include prefix token, entire body, source span, following tokens, failure phase
and complete diagnostic text. Cases cover actions/prologues/EOF, escaped quotes,
comments/continuations, nested braces, arithmetic slash/percent text, missing
modes/terminators and multiline tracking (including a multibyte escaped string).

Six native-only body cases independently assert hash comments and interpolation.
The protected.y program includes fake prologue/action terminators in native
comments, escaped delimiter text, literal fake refs and nested interpolation.
Both grammar frontends generate identical source; default and Logos generated
lexers compile and execute exact expected output.

At host b03ecac, the first 42 specs had 15 failures and ten errors; the initial
37-observation default oracle had 25 differences. After added boundary/DSL cases,
48 final specs pass. Scratch intake, source/native outputs, generated code and
executables live under temp/action-body-lexing. No old assertions were weakened.

Closeout gates: lint (150 files), native/Logos suites (387 examples each), build,
inventory (1,294 declarations / 453 tests; regex), all scoped oracles, generated
params/lexers and Alys. Focused upstream lexer/parser RSpec passes 268 examples
with mise Ruby 4.0.10. Reference and shard pins are unchanged; no regex-automata
runtime allocation issue surfaced.

## Retained scope and next area

This is the parser's three fixed body modes, not arbitrary Ruby regexp end-mode
semantics or full Crystal literal syntax (percent literals, heredocs and regex
expressions in actions remain outside scope). General grammar-file Unicode byte
versus character column conventions remain partial. Capture does not validate
embedded C/Crystal source syntax; source fallback behavior for malformed quoted
fragments is not replaced with a separate compiler.

The original escaped-literal/comment truncation reproductions now capture in
full. A separate top-level trivia intake found an unterminated-comment hang and
comment-aware rule-lookahead mismatch, outside C-declaration mode. Continue with
[lexer trivia and rule lookahead](lexer-trivia.md); its timeout-guarded evidence
must become durable failing tests before changes.
