# Locationless empty-production token contracts (queued)

Source Empty.new defaults location to nil and fixes s_value to "%empty"; native
Empty still requires a Location despite Base now permitting omission. Start with
Red tests for omitted/explicit nil location, then located construction identity,
text/display and inherited coordinate-guard behavior. Preserve the source fixture.

Complete the token capability through source/native empty productions, explicit
%empty nodes, builder adapters and nullable lowering. Distinguish a source-less
programmatic token from a located grammar occurrence; never fabricate a source
site to satisfy a Node. Characterize unsupported locationless adapter/preparation
errors separately. Check nullable/FIRST/lookahead and LALR/IELR graphs plus matching
source C/native empty/nonempty executions in both frontend/generated lexer modes.
Int's distinct integer-versus-string constructor domain remains a separate phase.

Exit: real Red/Green, complete paired token/lowering/state observations, affected
lexer/parser/diagnostic/runtime gates, accurate scoped ledger evidence and next
steps; commit, rebase, push and verify clean synchronization. Resolver audit stays
deferred, with no inferred repeated-prepare or automatic invalidation contract.
