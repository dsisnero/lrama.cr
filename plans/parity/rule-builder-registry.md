# Programmatic rule-builder registry (complete)

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

`Grammar#rule_builders=` retains the supplied typed array and shared builders.
Clearing the supplied array updates the registry, leaving the prior array intact;
`add_rule_builder` appends to the current array and returns it. Factory creation
remains detached and retains the supplied counters and grammar's stored resolver.
Only the missing typed setter needed a production change.

## Red and Green

`crystal spec spec/rule_builder_registry_spec.cr` first failed compilation with
undefined `rule_builders=` at the replacement-array identity assertion. Changing
the getter to a typed property made both identity/clear-and-append specs pass.
Four additional specs cover factory linkage and pre-prepare edits, inline array
replacement, explicit start selection and the exact empty-registry guard.
All six specs pass. Collector compiler setup and lint corrections are not Reds.

## Preparation, lowering and states

`make spec-rule-builders` compares 39 complete observations against the pinned
source in both frontends. Five direct cases retain original/replacement snapshots,
shared identities, clear/helper returns, factory defaults/linkage and independence
of already-prepared rules/index storage after replacing the builder registry.

Sixteen preparation and sixteen graph cases cover eight edited grammars in LALR
and IELR: reversed implicit start, filtered alternatives, a factory-built rule,
inline expansion, parameterized reuse, reversed explicit start, a midrule and an
empty production. Two more cases compare the complete empty-registry error and
retained empty storage. Snapshots include builder nodes/actions/tags/aliases/sites,
original retained builders, array replacement and element identities, normalized
IDs, raw/resolved symbols, locations, code/reference indices, precedence,
nullability, lineage, lookup buckets, resolver cache identity and contents, and
next counter values. Every graph retains ordered kernels/closures, transitions,
reductions/lookaheads and default reductions.

The factory case edits RHS/action, source line and precedence before one prepare.
Inline preparation replaces the supplied array with expanded builders while the
retained array keeps its original builder. Non-inline cases retain the assigned
array. Parameterized calls share the existing grammar resolver/cache and counters.
Factory nodes come from the same grammar; no foreign builder ownership is inferred.

## Generated execution and boundaries

Four source C programs and sixteen native parses across both frontend/generated
lexer modes compare complete stdout. Filtering alternatives yields 12; a factory
rule combines a two-token RHS with the original one-token action and yields 3;
inline substitution yields 14; clear/reappend before parameterized preparation
yields 14. Language-specific action syntax is explicit. Execution is separate
from direct verification counts, and no generated C/Crystal text identity is claimed.

Source completed RHS arrays and normalized rules are frozen; native collections
remain writable. Nil/dynamic builders and arbitrary integers versus checked Int32
IDs stay outside the typed domain. Replacing builders after preparation leaves
existing rules/index projections unchanged; automatic regeneration, repeated
prepare, foreign-grammar counters/resolvers and cached-builder edits are not
established. Seven reviewed ledger rows remain partial; no new ported claim.
The deferred resolver selection re-audit remains deferred.

## Gates and next

Lint passes 202 files and both audit helpers. Default/Logos suites each pass
1,408 examples; generated lexer, build and Alys pass. Affected parameterized
registry/contracts and raw lowering gates pass, as does runtime replay (192 native
parses and six source C hook-trace oracles). Unchanged upstream Parser/Grammar
RSpec passes 196 examples. Inventory and typed reconciliation pass with the
recorded 17 test-provider report warnings; declaration discovery and the
1,982-row SQLite/reference/export checks remain intact. Verification and scoped
eligibility pass 39 observations each for source/default native/Logos, without a
ported transition. [Archived receipts and gates](../receipts/rule-builders/README.md).
Next: [type declaration registry](type-declaration-registry.md), beginning with
replacement-array identity before tagged lowering and generated execution.
