# Locationless Empty-token evidence

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

`red-constructor.txt` records Empty.new requiring a location for
`crystal spec spec/empty_tokens_spec.cr`. The optional/nil argument made both
constructor cases pass (`green-constructor.txt`); `green.txt` records six passing
focused cases. Collector serializer, return-value setup and lint issues are not
feature Reds. The source/native add_rhs return is false; no assertions were weakened.

`verify.json` records 36 collected/executed/passed complete observations each for
source/default native/Logos, comparing every JSON row to the pinned source oracle.
Counts cover four constructors, subclass equality, one located adapter, two full
malformed-empty diagnostics, fourteen preparation snapshots and fourteen state
graphs. Nullable/FIRST fields retain their order; bitmap contents use the public
Bitmap.to_array API without claiming raw Ruby integer/native Set representation
identity. `effective-config.json` binds tools, dependencies, implementation,
collectors, fixtures and policy. `check.json` retains scoped eligibility without
applying a complete transition. Six reviewed ledger rows remain partial.

Two complete nil-location coordinate/adapter error snapshots are checked against
separate source/native fixtures in integration and excluded from the shared 36.
Ruby raises NoMethodError while native uses its explicit missing-location guard.
The source permits a nil-location node until add_rhs accesses its line; native
rejects the locationless token adapter earlier. Token location and builder RHS/line
remain unchanged in those paths. No source site is fabricated or field normalized.

`generated-execution.json` records eight source C and thirty-two native parses
across both frontend/generated lexer modes with full stdout. Explicit, parameterized,
inline and factory alternatives yield 7 for empty input and 4 for numeric input.
Execution is separate from direct receipt counts. `gates.json` records actual gates
and the existing inventory provider warning; `reconciliation.json` preserves real
native declarations and Ruby's source-only owner mapping limits.

Archived receipts retain their original project identity; fresh stores must
reverify. [Scope, native bounds and next](../../parity/locationless-empty-tokens.md).

The final eligibility gate initially identified a missing Node implementation
reference on the constructor row. Porting added the actual adapter reference and
exported revision 165; the archived receipt/check are the renewed passing evidence.
This ledger-reference correction is not behavioral Red evidence.
