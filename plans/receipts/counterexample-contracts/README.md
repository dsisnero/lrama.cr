# Counterexample path and derivation evidence

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). This is scoped behavior evidence,
not whole-Example/Counterexamples or complete-port signoff.

## Recorded Red and Green

The first spec passes nil paths to Example.new, as the source allows. Native
rejected the constructor overload ([Red](red-constructor.txt)); the
[source probe](source-constructor.json) retains nil paths and conflict identity.
Optional path storage now distinguishes missing, empty and supplied arrays.

Separate actual-compute regressions stub shortest-path search to return nil.
Native returned zero examples for both S/R and R/R; source retains an example
([Red](red-search.txt)). Both factories now preserve those examples and metadata.
Timeout exceptions and other existing search behavior are unchanged by this fix.

Source review identified distinct dispatch contracts: path-item methods read
stored paths directly, while derivation queries call public path getters. A
projected path must not fabricate missing stored item metadata. The native
implementation initially succeeded; an explicit assertion records the
[Red](red-stored-paths.txt). Item queries now guard stored fields, while lazy
independent derivation caches honor public projections, matching source.
[Focused Green](green-api.txt) passes all nine counterexample specs (seven new).

## Complete observable scope

`make spec-counterexample-contracts` compares 93 full shared observations from ten
grammars under LALR/IELR: S/R, R/R, duplicate terminal/empty alternatives, the
upstream paper example, long labels, start-target search, nullable derivation
branches, Unicode aliases and IELR state splitting. The fixtures preserve full
state/conflict graphs, transition/production map iteration order, StateItem path
sequences, recursive derivation trees, complete repeated reports and state
stability. Constructor combinations preserve array/conflict/symbol identity;
cache mutation, two missing-search cases and stored-versus-projected paths are
explicit records. No graph/path/report text is reduced to a generic result flag.

Ten invalid-call records are separate exact backend oracles, including projected
public paths with missing stored item metadata. Ruby raises NoMethodError; Crystal
uses checked missing-path errors or IndexError for explicit empty paths. Public
path readers remain observable after failed queries. The committed fixture files
live in `spec/fixtures/counterexample_contracts/`.

The 103-record source/native/Logos verification checks these payloads and backend
boundaries. It is distinct from native unit counts or CLI/generated execution.
Existing report acceptance compares 294 complete report/annotation/trace records
and 50 CLI workflows per frontend; eight generated programs execute 40 outcomes
and tie report state IDs to runtime behavior. Nearest upstream counterexample/Node
RSpec passes eight examples. Both full native suites pass 1,586 examples; lint,
build/Alys, inventory and typed reconciliation are recorded in [gates](gates.json).

## Ledger and remaining boundaries

[Verification](verify.json), [fresh check](check.json),
[configuration](effective-config.json) and [reconciliation](reconciliation.json)
retain revision 221 and exact source/target/tool fingerprints. Thirteen reviewed
decisions stay partial; eleven change missing to partial. No new ported completion
is applied; historical Derivation claims are not reclassified by this receipt.
Source private _derivations maps to native build_derivations by reviewed behavior,
not a falsely matching callable signature.

Native Item value types, typed/dynamic argument domains, invalid-map/item guards,
timing/timeouts and wider engine behavior remain scoped. Source-only Ruby discovery
and the unchanged seventeen provider warnings do not prove runtime coverage.

Reproduce `make spec-counterexample-contracts`, `make spec-analysis-reports` and
standard lint/test/Logos/build/Alys/inventory gates. Fresh scoped verification uses
`PORTING_WORKFLOW=plans/counterexample-contracts-workflow.json` and the documented
Porting toolchain in the current checkout's project store.
