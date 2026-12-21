# Programmatic rule-builder registry (queued)

Source `Grammar` exposes `attr_accessor :rule_builders` in
`lrama/lib/lrama/grammar.rb`; native currently has a getter-only array. Inspect
source `create_rule_builder`, `add_rule_builder`, inline resolution and
`normalize_rules` alongside native equivalents before writing changes.

First Red: parse a small grammar without preparing it, assign a replacement
array of its own builders and assert setter return, array identity and retained
builder identities. The missing native setter should fail compilation. Add
clear/reappend and supported builder edits before changing implementation.

Complete the registry capability through one preparation: source-owned counters,
resolver linkage, declaration order, inline/parameterized expansion, normalized
IDs, locations, actions and explicit start selection. Characterize append-helper
returns and preparation's array replacement/cache behavior from the source.
Do not assume automatic rebuild, foreign-grammar builder compatibility or repeated
prepare. Preserve the deferred symbol-resolver selection audit and native types.

Exit: Red becomes Green; complete paired registry/lowering observations and
LALR/IELR state results agree; edited pre-prepare builders drive matching source C
and native generated parses in both frontend/generated lexer modes. Run shared
gates and affected registry/lowering/runtime checks, update scoped parity and a
concrete next phase, then commit, rebase, push and verify clean synchronization.
