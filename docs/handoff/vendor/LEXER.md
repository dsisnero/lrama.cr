# Qualified U0 raw-string and chunk-scanner component

Frozen source `15a5a018`; ordinary vendor pin remains `6e5d75d` until migration.
[Red/Green, observations, integration and boundaries](../../receipts/vendor-lexer/README.md).

1. The original action/prologue body truncations and epilogue comment error have
   recorded Red/Green. Atomic source-shaped raw-string capture now preserves
   quotes, braces, delimiters and comments inside a valid raw literal. Plain chunks
   stop at `R`; malformed raw starts retain ordinary fallback/progress.
2. Ninety-eight normal source-backed examples compare complete bodies, spans,
   character/byte cursors, following tokens, reference fields and errors. They
   cover empty/16/17-character delimiters, malformed/unterminated fallback,
   adjacent literals, nesting, comments/continuations, Unicode, CRLF and EOF.
   `make spec-vendor-lexer` regenerates the actual frozen source and compares both
   frontends. Existing body/reference/trivia/directive/native-language controls remain.
3. Capture does not repair the source reference scanner's raw-string limitations:
   embedded quotes can expose inside references and hide outside references.
   Those source/native observations are explicit. Crystal interpolation, hash
   comments and `%lexer` patterns retain their native semantics; C-only action
   diagnostics and C++ execution are not claimed.
4. This completes the bounded lexer component only. U0 next requires the full
   418 changed/257 retired/2,327 added identities and all 334 stale claims reviewed,
   real Porting migration/export, affected-claim reverification and main acceptance
   before forward merges into core and ergonomics. Keep the isolated old-pin ledger,
   root shared store and original stash intact until reviewed migration.
