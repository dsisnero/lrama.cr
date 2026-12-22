# Sparse rule construction and query contracts (complete)

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). This phase closes nullable RHS
metadata and its prepared consumers, not whole-class Rule parity.
[Receipts](../receipts/sparse-rules/README.md).

## Red and Green

Source Rule initializes omitted `_rhs` and `rhs` to nil. The first focused spec
recorded three intended assertion failures: native returned [] for each field and
compared a sparse rule equal to an explicitly empty production. Setup/tool errors
are excluded. Constructor/accessors/setters now preserve omitted/explicit nil and
supplied-array identity. Sparse equality distinguishes nil from explicit arrays.

Native `_rhs!`/`rhs!` guard required lowering/resolved contexts. Lowering, symbol
resolution, states/items, tables, generator actions, reports, diagrams and tracers
use those readers instead of substituting arrays for missing metadata. RuleBuilder
also retains its actual lowered value instead of a missing-to-empty fallback.

Review found a second Red: checked readers initially bypassed overridden public
RHS projections by reading ivars. A ninth regression fails with missing raw RHS;
the Ruby probe confirms projected emptiness/identity. Guards now call the public
readers. Sparse literal/LHS-location and explicit-tag/position action projections
remain lazy; unused resolved symbols are not demanded.

The earlier native default-array extension is retired. The supplied-array
independence and manual empty-diagram fixtures now supply explicit empty arrays;
all assertions are retained. New nil contracts complement those array tests.

## Integration and gates

- 51 complete paired constructor/identity/query/action/lowering/state records
  agree across both frontends. Nine constructor combinations distinguish absent,
  empty and nonempty raw/resolved arrays. Twelve sparse action cases retain
  explicit positions, tags, original-rule context and location/index translations.
- Ordinary, empty, midrule, parameterized and inline grammars compare normalized,
  resolved and prepared metadata plus ten full LALR/IELR state graphs. Source
  private stages are characterized with send, not claimed as public native APIs.
- Sixteen complete invalid-call records preserve Ruby NoMethodError versus native
  checked-context errors. They remain separate backend oracles; no generic boolean
  normalization hides exception messages or state changes.
- Nine new specs / 41 focused Rule specs pass; both full suites pass 1,579 examples.
  Lint inspects 213 files. Source Code/Grammar RSpec passes 55 examples.
- Rule/code/diagram projections (104 observations), builder registry/lowering
  (39), normalized registry/index/state (16), their generated execution, existing
  runtime replay (24 parses in each of eight binaries, six source C trace programs),
  and the typed AST/actual CLI matrix (72 typed parses plus four CLI parses) pass.
  Build/Alys, inventory/preflight and typed reconciliation pass.
- Revision 195 records four partial decisions, including equality missing→partial.
  Counts are 233 ported / 312 partial / 13 divergence / 1,424 missing. Fresh
  verify/check is eligible for 67 records per collector. No ported transition is
  applied. Source-only discovery retains its seventeen baseline provider warnings.

## Boundaries and next

Native checked errors, unresolved-LHS display fallback, hash behavior, typed value
bounds and collection freezing remain explicit. Paired records, native regression
success and structural mappings do not certify the whole Rule class or port.

Next: [counterexample paths and derivations](counterexample-contracts.md), starting
with a failing nil-path constructor/reader contract, then array identity, actual
conflict/search paths, cached derivations and full reports. State/report/CLI and
full acceptance/ledger closeout remain in the [goal roadmap](port-completion.md).
