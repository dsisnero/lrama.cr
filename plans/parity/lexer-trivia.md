# Lexer trivia and rule lookahead — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Hang and vendor verification

The vendored Ruby lexer does not hang: Lexer#lex_comment scans for the closing
marker once and raises a located `Unterminated comment` error if absent. All
seven malformed cases finish under the same five-second subprocess guard used
for native probes. The reference checkout remains unchanged.

The Crystal port previously repeated a loop without advancing when neither a
closing marker nor a newline remained. Input `/* missing` exceeded the initial
two-second CLI guard and the subsequent compiled audit's five-second guard.
Input `/*` silently succeeded. Native lex_comment now follows the source's
scan-or-error behavior; both cases raise immediately. Multiline tracking retains
the source's comment-head convention rather than inventing new positions.

## Lookahead and positions

Rule-header lookahead duplicates the scanner and skips whitespace, closed block
comments and line comments around the optional named-LHS brackets and colon.
Incomplete/invalid brackets remain ordinary tokens for later consumption.
Lookahead uses the shared identifier pattern and does not materialize the
remaining input. A scanner subclass that rejects `rest` guards this property.

Actual trivia consumption distinguishes newlines from other whitespace, and
recognizes line comments with LF, CRLF or EOF endings. The exact source example
with Japanese comments and indented tokens now preserves token spans. Current
Ruby column calculation counts characters in a byte slice; the old blanket claim
that it always reports byte columns was incorrect. Wider Unicode/invalid-byte
scanner domains remain unaudited.

## Durable verification

`spec/lexer_trivia_spec.cr` adds 36 specs. Before the fix these had seven failures
and five errors; the separately bounded compiled audit timed out. The ordinary
suite invokes its malformed-comment example in a child spec executable using
scripts/audit/trivia_timeout.py, so a future loop fails within five seconds.
Python 3 is required for this guard; it uses only the standard library. The child
is killed and reaped on timeout, and diagnostics/partial output are retained.

`make spec-trivia` builds probes before applying the timeout and compares 41
complete observations against the vendored Ruby source in both grammar
frontends: 36 lexical cases (seven malformed) and five parsed rule builders.
It compares token kinds, semantic payloads, spans and complete diagnostics.
The INTEGER case uses native Token::Int#value against Ruby's integer s_value;
the native raw-string storage API is outside this feature's signoff. No rows or
error text are filtered. Closed/malformed trivia, aliases, non-rule identifiers,
incomplete brackets and following tokens are covered. The generated commented-LHS
parser has identical source from both frontends and executes through both
generated lexer backends. Scratch evidence stays under temp/lexer-trivia/.

Closeout: lint (151 files), native/Logos suites (423 examples each), build,
regex inventory (1,294 declarations / 453 tests), all existing scoped paired
oracles, generated lexer/parameter checks and Alys. No shard allocation defect
was demonstrated; dependency and vendor pins are unchanged.

## Next area

[Directive token boundaries](lexer-directive-boundaries.md) are now complete.
Continue with [Rule value/display contracts](rule-values.md), then the remaining
Rule/default/collection and resolver audits in the upgrade plan.
EOF/action-body capture retains its separate native literal/DSL boundaries.
