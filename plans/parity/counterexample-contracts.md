# Counterexample paths and derivation contracts (complete)

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). This feature closes nullable
path representation and source-derived search/derivation/report integration;
whole-class and complete-port claims remain outside its scoped evidence.
[Receipts](../receipts/counterexample-contracts/README.md).

## Red and Green

The source Example constructor accepts nil paths. Native rejected the same call
with an overload error; this was the intended API Red, not setup/tool failure.
Optional readers/storage now retain nil, empty and supplied arrays by identity.

Two separate compute Reds returned zero examples when shortest-path search was
stubbed to nil; source retains an example for both S/R and R/R. Both native
factories now retain the missing-path example and its conflict metadata. Missing
or empty path queries retain checked native errors rather than fabricating paths.

A third Red preserves the exact source dispatch distinction: item queries read
stored fields, while lazy derivation methods call public path getters. Native
initially allowed projected public paths to replace missing stored item metadata.
The source-backed regression now passes: field-based item guards reject that
case, and independent derivation caches use the public projections. Shared-array
mutation remains visible through readers while cached trees keep their identity.

## Integration and gates

- 93 complete shared records agree with source across both frontends. Ten grammars
  under LALR/IELR cover S/R, R/R, duplicate terminal/empty alternatives, the upstream
  paper example, long labels, start-target search, nullable branches, Unicode and
  state splitting. Full graphs/maps, ordered StateItem paths, recursive derivation
  trees, complete/repeated reports and unchanged state payloads are compared.
- Nine constructor combinations, cache mutation, public projections versus stored
  data and two actual-compute missing-search cases are explicit. Ten complete
  invalid-call records preserve NoMethodError versus checked/IndexError boundaries.
  Source/private helper naming differs; source _derivations maps to build_derivations.
- Nine focused counterexample specs (seven new), both 1,586-example full suites,
  lint (214 files), eight unchanged upstream counterexample/Node examples,
  build/Alys, inventory/preflight and typed reconciliation pass.
- Existing report/CLI acceptance passes 294 complete observations and 50 CLI
  workflows per frontend; eight generated programs execute 40 parse outcomes and
  connect reported state IDs to runtime behavior. No runtime output assertions
  or source expectations are weakened.
- Fresh verification/check is eligible at revision 221 for 103 records per
  collector. Thirteen decisions stay partial; eleven move missing→partial.
  Counts: 233 ported / 323 partial / 13 divergence / 1,413 missing. No new ported
  completion is applied; historical Derivation claims are not reclassified.
  Source-only discovery retains seventeen baseline provider warnings.

## Boundaries and next

Typed/dynamic argument domains, Item value semantics, invalid-map/item guards,
timing/timeouts and broader search surfaces remain explicit native boundaries.
The scoped records and regression gates do not certify whole-class parity.

Next: [CLI define values and input lifecycle](cli-lifecycle-contracts.md), beginning
with Red bare -D nil versus explicit empty and comma/equals-containing values,
then option/argv identity, IO ownership and actual CLI/generated execution. Full
acceptance and residual state/report/API review remain in the
[goal roadmap](port-completion.md).
