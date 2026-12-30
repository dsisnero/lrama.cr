# Queued U0 raw-string and chunk-scanner qualification

Frozen source `15a5a018`; ordinary vendor pin remains `6e5d75d` until migration.
Source: `lib/lrama/lexer.rb` C_COMMENTS_AND_RAW_STRING, C_ACTION_CHUNK,
C_PROLOGUE_CHUNK/C_EPILOGUE_CHUNK and `spec/lrama/lexer_spec.rb`, including the
fast/slow epilogue observations. Keep the existing 41 trivia controls.

1. First actionable contract: pair complete code tokens, spans and cursor/next
   tokens for `const char *s = R"x("} {)x"; $$ = 1; }` with end symbol `}`.
   Source's raw-string scanner preserves the embedded quote/braces. The native
   scalar scanner currently consumes `R` as ordinary text and then a regular
   quoted string; capture the actual mismatch as Red before editing it.
2. Qualify action, prologue and epilogue capture, raw delimiters (including empty
   and boundary lengths), malformed/unterminated forms, escaped characters,
   comments/continuations, final newline handling, CRLF and Unicode coordinates.
   Compare reference exclusions as well as capture so dollar/location text inside
   literals is not reinterpreted. Use source-backed fixtures and document native
   adapters; opaque C++ text capture is not C++ execution support.
3. Preserve native Crystal interpolation/hash comments and `%lexer` slash-pattern
   capture; do not replace those native semantics with an unchecked C-only regex.
   Run both frontends, existing body/reference/directive/trivia, CLI, generated
   runtime, typed/stdlib and unit-policy gates with normal/source comparisons.
4. Record bounds, actual Red/Green, integration and inventory evidence; refresh
   canonical Where we are / Next up and commit/synchronize the complete capability.
   U0 still requires full 418 changed/257 retired/2,327 added and 334 stale claim
   review, real Porting migration and main qualification before forward merges.
