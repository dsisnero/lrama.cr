# Action-body literal and comment lexing — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Resume AGENTS.md gates before starting a separate atomic feature.

## Surfaced phase boundary

UserCode reference exclusion/interpolation is complete at its recorded scope.
Lexer#lex_c_code runs first and still uses lazy quote patterns and ordinary
chunks that do not protect comment contents. The nested-brace terminator guard
is now fixed; remaining failures must be reproduced at body capture, not worked
around in reference binding.

Construct a Lexer over `body + "};"`, set status to :c_declaration and end_symbol
to "}", then inspect next_token's code/site and the still-unconsumed delimiter:

| Body | Ruby | Native at intake |
| --- | --- | --- |
| `printf("escaped \"} text"); $1;` | full body | truncates at literal `}` |
| `/* } $9 */ $1;` | full body | truncates at comment `}` |

Reproduction scripts/results live under temp/action-reference-quoting/body-intake*.
Put durable failing fixtures/specs in the repo before changes.

## First feature

1. Read current upstream Lexer#lex_c_code and nearest lexer action-string/comment
   specs, plus native lex_c_code/scan_c_code_chunk and position tracking. Compare
   escaped quote/backslash and character literals, braces/end markers inside
   literals/comments, LF/CRLF continuations and unterminated comments. Compare
   exact payloads, spans, errors and following tokens in both grammar frontends.
2. Preserve ordinary nested braces and distinct end modes (`}`, `%}`, EOF). Track
   newlines inside a whole protected fragment correctly, not only its line count.
   Keep the existing EOF final-newline behavior and prologue close consumption.
3. Keep native Crystal hash comments and interpolation explicit. Add cases with
   braces inside hash comments and nested interpolation strings; source C and
   native extension assertions need separate expected contracts. Reuse the
   existing scanner path, with progress guaranteed on malformed input. Do not
   install a second lexer or silently accept truncated code.
4. Port failing source specs, then fix capture and exercise parse/prepare/binding
   and generated execution. Run lint/test/inventory/build, all scoped oracles,
   generated params, both lexer paths and Alys plus relevant upstream specs.
   Refresh inventory/plan, commit and sync before another feature.

Then complete remaining parser/Rule/default/collection audits and state analysis
(Digraph/bitmap iteration/LALR/IELR), CLI/reporting and broader codegen in the
upgrade plan. Preserve native output/collection decisions and current pins.
