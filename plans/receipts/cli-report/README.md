# CLI command, logger, reporter and tracer evidence

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). This archive completes the queued
CLI command/logger/reporter/tracer public-contract phase after the
[CLI lifecycle phase](../cli-lifecycle/README.md).

## Recorded Red and Green

The new public surfaces were absent before this phase:
[Red command](red-command.txt) records the missing `Lrama::Command` compile
failure; [Red contracts](red-contracts.txt) records the missing Reporter keyword
constructor overload. Source probe comparisons also found `Reporter#report`
returned the state array in Ruby while native returned nil, and direct tracer
subclasses (`Actions`, `Rules`, `OnlyExplicitRules`, `Closure`, `State`) did not
exist in Crystal.

Native now provides a source-shaped `Lrama::Command` (CLI delegates to it),
keyword options alongside the original Hash adapters, `Reporter#report` /
`Reporter::States#report` returning `states.states`, and all five public tracer
subclasses composed by `Lrama::Tracer`. Fourteen focused examples in
[`spec/cli_report_contracts_spec.cr`](../../../spec/cli_report_contracts_spec.cr)
and [`spec/command_contracts_spec.cr`](../../../spec/command_contracts_spec.cr)
pass.

## Shared observation and boundary scope

`make spec-cli-report` compares **70 complete shared observations per grammar
frontend** plus five explicit per-language boundaries:

- 26 Reporter profiles across conflict/IELR grammars cover every report option,
  unknown keys, ordered report text, return identity and subreport ordering.
- 18 Tracer profiles and 17 direct sub-tracer cases cover keyword/Hash routing,
  ignored unknown options, explicit-rules behavior, closures and state/list traces.
- One Logger sequence verifies exact output and returned stream identity; four
  duration observations verify disabled return, enable/enabled flags, retention
  and no timing output while disabled.
- Four Command workflows verify source ordering (`read_input`, grammar build/
  merge/prepare, status/table computation, report, trace/diagram, validation,
  output, warnings), return nil, file/STDIN ownership and STDIN retention, report
  text and output replacement.
- Separate source/native boundaries preserve direct `only_explicit_rules` alias
  behavior, unsupported Reporter::Profile gem modules, source `SystemExit` versus
  native `States::ConflictError` on Command conflicts, and source header success
  versus native explicit header error. CLI help/error boundaries remain in the
  lifecycle archive.

Fixtures/collectors live under `spec/fixtures/cli_report_contracts/`,
`scripts/audit/cli_report_contracts.{rb,cr}` and
`spec/integration/cli_report_contracts.sh`; scratch output stays under
`temp/cli-report-contracts/`.

## Ledger and verification

117 non-namespace Command/Logger/Reporter/Profile/Tracer rows were reviewed and
updated through Porting. **Ten methods completed to `ported`** with fresh source/
native/Logos verification, check and completion receipts: five Logger methods and
the five public tracer subclass constructors. Four optional Ruby profile-gem
methods are **intentional divergences** (native `Profiler.run` plus GC/time
summaries replace `stackprof`/`memory_profiler`); the remaining rows retain
explicit partial boundaries (C/Crystal output, header support, TTY styling,
error classes, Hash adapters, source Terms quirk, timing nondeterminism).

Canonical revision **358**: 244 `ported`, 363 `partial`, 17
`intentional_divergence`, 1,358 `missing`. [Verification](verify.json),
[check](check.json), [completion preview](complete-preview.json) and
[completion](complete.json) are the primary receipts; additional per-method
`verify-*`, `check-*` and `complete-*` files preserve the other nine completed
methods. [Effective configuration](effective-config.json),
[typed reconciliation](reconciliation.json) and [gate hashes](gates.json) are
archived alongside the full upstream RSpec 803-example pass (isolated git
config), 1,611 native examples, lint (223 files), CLI/report/lifecycle and
diagnostic/report suites, Logos, build/Alys and inventory. A fresh
[verify](verify-current.json)/[check](check-current.json) at final revision 358
(invoked on the completed Logger#warn policy) is eligible after all ledger and
archive edits.

## Remaining boundaries and next phase

Optional Ruby profile gems, source C templates/header generation, TTY error
styling, Ruby `StringIO`/`.read` APIs, Hash positional adapters and source
`SystemExit` conflict exits remain deliberate native boundaries. The next queued
phase is [full acceptance and ledger closeout](../../parity/full-acceptance-closeout.md);
the resolver re-audit remains deferred at the user's request.
