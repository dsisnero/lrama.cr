# Programmatic integer-token value contracts (queued)

Source Int inherits Base construction and stores an Integer s_value; the source
lexer applies Integer(digits) before constructing it. Native Int currently accepts
String text, stores that string and exposes a separate checked Int32 value. Inspect
both token and lexer/parser consumers before changing this representation.

First Red: construct Int with a real location and Integer 7, then assert the source
public s_value value/type, display and retained location. This isolates the value
contract from the separate missing locationless constructor. Characterize omitted/
explicit nil sites, signed/zero values, decimal/octal lexing and invalid digits,
plus the native String/value compatibility API. Keep wider Ruby integer domains
and native checked bounds explicit rather than silently truncating or stringifying.

Complete the capability through numeric declarations (%expect, token codes,
precedence/directive consumers) and generated parsing in both frontend/generated
lexer modes. Compare full diagnostics, token sites, lowered rules and states where
values affect them. Exit: real Red/Green, complete paired API/consumer observations,
execution and affected shared gates; accurate scoped ledger/next steps; commit,
rebase, push and verify clean synchronization. Resolver audit remains deferred.
