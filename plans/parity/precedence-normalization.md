# Precedence normalization and collection contracts — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Implemented behavior

Grammar#sort_precedence no longer silently converts a missing symbol number to
zero. It computes keys before sorting, accepts a singleton nil key or all-nil
keys, and raises ArgumentError when numbered and unnumbered keys must compare.
A failed comparison leaves the canonical array's order and element references
unchanged. Successful normalization sorts by symbol number, retains equal-key
order and returns the original collection. Precedence rank remains independent
of normalized symbol order; duplicate diagnostics retain the first declaration
for each symbol.

The implementation uses one temporary decorated sort, then updates the existing
canonical array, matching the previous Array#sort_by! storage pattern. There is
no second retained collection or alternate evaluator. An absent symbol still
uses the explicit native guard during preparation.

## Characterization

`make spec-normalization` runs scripts/audit/precedence_normalization.{rb,cr}:
29 paired snapshots agree on parsed declaration/rank versus symbol order,
mixed tags, duplicate declaration diagnostics, manual reserved/tied/nil keys,
collection identity, missing-symbol rejection and prepare-time comparison errors.
The executable exposes the private sorting boundary only in audit code.

The comparison includes all snapshot output, with exact duplicate diagnostics.
Malformed manual metadata compares exception outcomes and post-failure state;
its exception wording/class names are deliberately not parity claims. Full raw
errors are saved separately as temp/precedence-normalization/*-errors.log.
Ruby's mixed-key ArgumentError messages depend on comparator orientation;
native raises "Precedence symbol numbers are not comparable". Missing-symbol
errors are Ruby NoMethodError versus the native explicit Exception guard.

At host 8bc24b7, seven new specs had three failures and the initial 27 paired
snapshots had three mismatches. All seven now pass; the final oracle also adds
missing-symbol and prepare-phase snapshots. Initial/final logs stay under
temp/precedence-normalization. Existing assertions were not weakened.

## Explicit native collection contract

The source and native collection modes are checked separately, without treating
the differing results as parity. The Ruby audit asserts its freeze contract;
native specs and the Crystal audit assert the retained Array API:

| Observation after successful preparation | Ruby | Native |
| --- | --- | --- |
| Same canonical collection object | yes | yes |
| Precedence fields remain mutable | yes | yes |
| Array accepts further declarations | no, FrozenError | yes |
| Failed post-prepare add preserves symbol's old precedence | yes | add succeeds and updates it |

Crystal's standard Array has no runtime freeze facility. Native callers and
existing specs use Array operations directly, so this feature retains that API
and documents its mutability divergence. No shallow copy getter or incomplete
freeze facade is introduced. Other Grammar arrays are not signed off by this
choice. The sort_precedence inventory row remains partial for collection
freezing, typed metadata domains and exception wording.

## Checks and following work

Closeout gates: native lint (146 files), native/Logos specs (242 examples each),
build, inventory (1,294 declarations / 453 tests; regex), all nine scoped oracles,
generated lexers and Alys. Current upstream Grammar/parser RSpec passes 196
examples with mise Ruby 4.0.10. Reference and dependency pins are unchanged.
No regex-automata runtime allocation issue surfaced.

Following feature (now complete): [plural parameters in generated Crystal APIs](generator-params.md), followed
by remaining frontend/Rule collections and state/output work in the upgrade plan.
