# Token reference metadata and marking (queued)

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

First Red: source `Lexer::Token::Base#referred` returns nil immediately after
construction (`lrama/lib/lrama/lexer/token/base.rb:10-19`); native only exposes
`referred?` and initializes false. Add the bare reader and preserve nil/false/true
mutation while retaining the native Boolean predicate convenience.

Cover located/locationless Base, Ident, Int, Empty, Tag and UserCode construction,
setter results, equality/display independence and repeated mutation. Then follow
RuleBuilder reference resolution and mark_rhs_node_referred through named/numeric
midrule references: unmarked actions remain nil, referenced actions become true,
and @ versus $@ synthetic naming and action references agree with source.

Exit checks: exact paired metadata and prepared midrule/parameterized snapshots,
LALR/IELR integration, generated semantic values and runtime traces across both
frontend/generated lexer modes; relevant existing token/reference/quoting gates;
full lint/test/inventory, scoped ledger verification, refreshed next rule-projection
phase, and commit/rebase/push/clean synchronization. Dynamic non-Boolean source
setter inputs remain explicit unless the supported contract is expanded with tests.
