# Locationless empty-production token contracts (complete)

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

Empty now defaults location to nil, while retaining fixed `%empty` text. Omission,
explicit nil and real locations preserve their provenance. Equality retains the
runtime-class guard, including subclasses; a normal Ident with `%empty` text does
not equal Empty. Existing positional located construction remains supported.

## Red and Green

`crystal spec spec/empty_tokens_spec.cr` first failed compilation because Empty.new
required one location argument. Making that argument optional/nil turned both
constructor cases Green. Four more specs cover actual site identity/coordinates,
locationless adapter rejection before mutation, a factory-built nullable rule,
and a located parsed `%empty` occurrence. All six cases pass. Collector serializer,
return-value setup and lint corrections are not contract Reds. No assertions were
weakened; add_rhs's actual source/native return is false, rather than an array.

## Lowering, nullable/FIRST and state evidence

`make spec-empty-tokens` compares 36 complete observations per frontend: four
constructors, one subclass comparison, one located adapter, two complete malformed
empty diagnostics, fourteen preparation snapshots and fourteen LALR/IELR graphs.
Cases cover implicit/explicit empties, alternatives, nullable chains, parameterized
and inline empties, and a factory replacement using the grammar's own counters and
locations. Snapshots retain original/edited/prepared builder RHS nodes and sites,
helper return, normalized IDs/raw and resolved symbols, tags/code, source lines,
nullability, precedence, lineage and lookup buckets. Symbol snapshots retain ordered
FIRST sets and nullable flags; bitmap contents use the public Bitmap.to_array API.
Raw Ruby integer/native Set storage is not equated. Graphs retain every ordered
kernel/closure, transition, reduction/lookahead and default reduction.

Native's located token adapter agrees with constructing a source Empty node at the
same supplied site; no source occurrence is fabricated. An unlocated token can be
inspected independently, but cannot supply a source-required native Node location.
Two complete source/native error snapshots are checked separately: coordinate
access and attempted builder insertion. Ruby raises NoMethodError on nil; native
raises `Token has no source location`. Both leave the token location nil and builder
RHS/line unchanged. These are explicit exception/adapter boundaries, excluded from
the shared 36 counts. The source accepts a nil-location node until add_rhs accesses
its line; the native token adapter rejects earlier. No nil-node parity is claimed.

## Generated execution and bounds

Eight source C parses and thirty-two native parses across both frontend/generated
lexer modes compare complete stdout. Explicit, parameterized, inline and factory
alternatives each accept empty input (value 7) and a number (value 4). The factory
uses a new Empty token at its own grammar's existing `%empty` site and retains the
other numeric alternative. Action code/tag syntax differs by generated language;
text identity is not claimed. Execution is separate from receipt counts.

All six reviewed ledger rows remain partial for native typed/dynamic inputs,
freezing, wider numeric domains, nil-node construction, helper return domains beyond
observed add_rhs, repeated prepare and automatic invalidation. Resolver selection
re-audit remains deferred. Empty's native positional convenience remains explicit.

## Gates and next

All gates pass: lint 205 files and both audit helpers; default/Logos suites pass
1,426 examples each; generated lexer, build and Alys. Existing token (70), raw
lowering and implicit-empty warning (80) observations plus generated execution
pass. Runtime replay passes 192 native parses and six source C hook-trace oracles.
Unchanged upstream lexer/Grammar/Parser RSpec passes 281 examples. Inventory checks
1,982 rows and typed reconciliation/worklist, retaining the baseline 17 test-provider
report warnings. Source/default native/Logos verification and scoped eligibility
pass 36 shared observations each without applying a ported completion.
[Archived Red/Green, receipts, complete boundaries and gates](../receipts/empty-tokens/README.md).
Next: [integer-token value contracts](integer-token-values.md), starting with a
located integer-valued constructor Red before locationless and directive checks.
