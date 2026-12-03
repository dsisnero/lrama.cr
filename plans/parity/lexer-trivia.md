# Lexer trivia and rule lookahead — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Resume AGENTS.md gates before starting a separate atomic feature.

## Verified intake

These are top-level grammar tokens, separate from the completed action-body
capture feature. Native consume_whitespace_and_comments/lex_comment and
identifier_followed_by_colon? still differ from current source:

- Input `/* missing`: Ruby raises `Unterminated comment`. Native CLI exceeded a
  two-second subprocess timeout and was killed by the harness. The native comment
  loop does not advance when neither a closing marker nor newline is found.
  Never run this reproduction without a process timeout until it is fixed.
- Input `expr /* note */ :`: Ruby's next token is IDENT_COLON. Native uses only
  whitespace in its lookahead. The complete grammar `%%\nexpr /* note */ : ;\n`
  fails in native parsing at EOF instead of producing the empty rule.

Intake files/results are under temp/action-body-lexing/trivia-intake* and
lookahead-intake*. Rebuild a durable paired corpus and failing specs first.

## First feature

1. Read current Lexer#lex_token/#lex_comment/#identifier_colon?/#skip_trivia and
   nearest lexer/parser specs, plus native trivia consumption and lookahead.
   Preserve source pin/regex inventory and the new C-body/DSL mode boundaries.
2. Characterize whitespace, closed/unterminated block comments, line comments at
   LF/CRLF/EOF, and exact token/error spans. Compare identifiers with comments
   before colon and around optional named-reference brackets. Include non-rule
   identifiers and malformed bracket/EOF cases so lookahead does not consume or
   misclassify input. Use actual pinned source trivia semantics; do not assume
   action-body continuation rules also apply to grammar trivia.
3. Fix progress/error handling in the existing scanner and use comment-aware
   non-consuming lookahead. Add timeout-guarded subprocess coverage for malformed
   input so regressions fail instead of hanging the suite. Preserve actual
   consumption/location state and both default/Logos frontends.
4. Exercise parser rule construction, then run lint/test/inventory/build, all
   scoped oracles, generated programs and Alys plus relevant source specs.
   Refresh inventory/plan, commit and sync before the next feature.

Then finish remaining parser/Rule/default/collection audits and state analysis
(Digraph/bitmap iteration/LALR/IELR), CLI/reporting and broader codegen in the
upgrade plan. Keep native interpolation, output and collection decisions explicit.
