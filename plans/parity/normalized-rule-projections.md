# Programmatic normalized-rule projections (queued)

Start from source `Grammar`'s `attr_accessor :rules, :sym_to_rules` in
`lrama/lib/lrama/grammar.rb`, its preparation index construction and
`find_rules_by_symbol` / `find_rules_by_symbol!` queries. Native currently exposes
getter-only arrays/hash. Preserve the deferred symbol-resolver selection audit.

First Red: prepare a small grammar, assign a replacement typed `rules` array and
assert setter return and getter object identity; source accepts the assignment,
while native has no setter. Add the corresponding replacement `sym_to_rules`
hash contract before implementation. Use real source observations to establish
whether assignments rebuild either view automatically; do not invent invalidation.

Treat these as one capability: canonical normalized rules, independent index
storage and query behavior after replacement, mutation, clearing and missing
entries. Compare complete ordered rule/index payloads, identities, return values
and exact failures. Keep nil/uninitialized-symbol, Int32, typed collection and
post-prepare lifecycle boundaries explicit. Verify generated states and execution
from supported edits before state computation, in both frontends and generated
lexer modes. Do not imply repeated prepare or mutation of already-built states.

Exit: recorded Red becomes Green; paired query/index/lifecycle observations and
source C versus native generated executions agree within documented domains.
Run shared lint/test/inventory and affected lowering/runtime gates; update scoped
ledger evidence, parity and the next actionable phase, then commit and sync.
