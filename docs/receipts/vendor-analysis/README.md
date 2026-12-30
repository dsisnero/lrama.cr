# U0 state visibility, IELR redirect order and retirement review

This is a bounded behavior intake on `chore/vendor-main-update`, based on
`18e0c45`, against frozen Ruby source `15a5a018d11f59d04503b7591ce716d35f2bb565`.
Ordinary vendor/ledger pin remains `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
U0 is still active. No vendor update, ledger mutation, identity mapping, completion
carry, main merge or forward branch integration is claimed here.

## Contracts and implementation

Latest source finalizes LALR/IELR by removing states unreachable through selected
transitions, unless `%define lr.keep-unreachable-state` is true. The full graph
still retains disabled shifts and omitted states. Active states have dense IDs;
`states_in_creation_order` preserves creation order (IDs can differ from array
positions). Membership tests object identity in the active array. Before IELR,
restore any pruned LALR graph and creation IDs, then recompute conflicts and split.
Renumbering remaps the native ID-keyed lookback and LA caches. Native caches keyed
by state objects retain their objects. Source compact SharedClosure/Lookaheads
storage and public APIs have not been ported by this change.

IELR reports traverse original cores in creation order, sort active members by
ID, suppress groups with fewer than two active members, filter disabled incoming
edges and annotations involving omitted destinations, and label an omitted LALR
origin explicitly. The old private grouping helper remains a compatibility
adapter. Existing reporter assertions remain intact.

Upstream fix `4e7eb37d4b6a32ac2b7f312ef6f0baca1649a32e` redirects an already
recomputed transition before recursively merging lookaheads. The old native order
rejected `t0 t1 t1 t1 t0` in the unchanged upstream redirect fixture. The recursive
merge fixture's `t0 t0 t2 t1 t3 t1 t2` remains a passing control.

## Red and Green

Commands use the root absolute `CRYSTAL_CACHE_DIR` and `TMPDIR=temp/vendor-update-logs/tmp`;
Crystal builds run sequentially. Fresh root and isolated candidate baselines are
in the two `analysis-baseline-*-gates.json` files. Root retains its known shared
store/export mismatch; the isolated candidate passes inventory (1,982 rows,
17 known warnings). Neither store nor stash is reset.

- Report Red: `crystal spec spec/vendor_analysis_spec.cr`, two examples/two
  contract failures. [Log](analysis-report-red.txt).
- Runtime Red: same command after adding the two source sentence controls,
  four examples/one contract failure; actual `Runtime::Parser`, not a simulator.
  [Log](analysis-redirect-red.txt).
- Validation Red: `crystal spec temp/vendor-analysis/boolean_validation_spec.cr`,
  one example/one contract failure: no error during `Grammar#validate!`. The
  isolated example is now maintained in the normal vendor-analysis spec.
  [Log](analysis-boolean-validation-red.txt); [source result](source-boolean-validation.json).
  Calling the Boolean validator after symbol validation matches the frozen source.
- Expanded Green: same normal command, 14 examples/zero failures or errors.
  [Log](analysis-expanded-green.txt). Covers both reports, both canonical
  sentences, active/creation membership and numbering, graph restoration,
  disabled/full transitions, Boolean values/validation timing, nonassoc errors
  and reporter reuse.
- `make spec-vendor-analysis` with `VENDOR_INTAKE_SOURCE` pointing at the frozen
  checkout: four complete source reports/state counts/creation-ID permutations
  and complete lookback/LA maps match each native frontend. Numeric relation
  keys, term sets and goto tuples are sorted for comparison; report text and
  creation-ID order are compared verbatim. Eight source C parsers and 32 native
  parser configurations match over 60 inputs per complete configuration set;
  the source corpus has 32 accepts and 28 rejects; parser reuse includes
  valid/invalid sentences, both retention policies,
  both grammar frontends and both generated lexer backends.
  [Log](analysis-generated.txt). Drivers and fixtures are maintained in
  `scripts/audit/vendor_analysis*`, `spec/fixtures/vendor/analysis/` and
  `spec/integration/vendor_analysis.sh`.
- Source C uses original character/named-token grammars. Native execution uses
  explicit named-token/lexer adapters. This compares accept/reject outcomes,
  without claiming exact table identity after token renaming. Four report cases
  use the original grammar and compare exact IDs/text. Runners have a 30-second
  execution timeout; bounded sentences do not prove language equivalence.
- The existing 41 complete lexer trivia observations match the frozen source,
  using `ruby scripts/audit/lexer_trivia.rb "$VENDOR_INTAKE_SOURCE"` and the
  native probe. This does not qualify new raw-string or chunk-scanner contracts.

The ordinary pinned report/CLI adapters explicitly insert
`%define lr.keep-unreachable-state true` before the grammar separator for both
source and native inputs. That oracle predates default pruning. All 294 report
and annotation observations and all CLI output comparisons are retained; latest
default behavior is tested independently against the frozen source. Origin and
raw table-layout comparisons likewise set retention explicitly for both sides.
The normal table specs keep their default pruning policy; the helper's retention
argument is opt-in for the historical oracle audit. No matrix/report rows or
assertions were dropped.

## Retirement decisions

[Ten reviewed source retirements](retirements-reviewed.json) records old IDs,
source replacements, retained native adapters and evidence limits. Source
structure changed; none establishes a one-to-one identity alias or automatic
ported completion. These are review records, not Porting ledger edits. During
migration, retire the old source occurrences through real Porting and classify
new occurrences separately; retain native compatibility behavior.

## Acceptance and remaining work

[Final gates](gates.json) and [output summaries](gate-output.txt) pass: lint 239,
default/actual Logos 1,748 each, inventory 1,982 (17 known provider warnings), build,
report/CLI lifecycle, transitions, kernel follows, items, origins, annotations,
materialization, raw tables, lexer trivia, parameters, runtime execution, typed
semantic values, vendor intake and the full 82/164/328 inline/stdlib matrix.
Fourteen focused tests are normal specs; `make spec-vendor-analysis` is a maintained
required U0 generated acceptance gate. Crystal 1.22.3 / LLVM 23.1.8 and Ruby 4.1.0
ran these checks. Final normal/frontend/inventory/build checks were rerun after
the validation-only fix. Generated acceptance covers both valid Boolean policies.

[Gate history](gates-history.json) retains the two initial old-pin origin/table
policy mismatches; explicit full-graph adapters repaired them without removing
observations or assertions. The final entry for every command passes.
 U0 still requires review of all 418 changed/257 retired/2,327 added rows,
334 stale claims, current table-layout and remaining lexer contracts, a reviewed
real Porting migration and main qualification. Then integrate main → core →
ergonomics with each branch's gates; E2 remains paused.

## Ergonomics handoff refresh

Implementation and source/native acceptance live only on the isolated main-based
`chore/vendor-main-update` checkpoint `8581174543c41ad82b723e75d21ac667bfa9ea86`. Paths and commands above
refer to `temp/vendor-main-update`; this ergonomics change mirrors documentation
and evidence only. Main/core/vendor pins, the shared root ledger and original
stash remain unchanged. Root documentation gates are recorded separately in
`root-gates.json`; its known inventory store/export mismatch is preserved.

Root refresh: preflight, lint 283 and default 1,930 pass. Inventory reproduces
only the recorded `Store differs from committed export` failure; the preserved
shared store is untouched. The isolated update branch passes inventory 1,982.
