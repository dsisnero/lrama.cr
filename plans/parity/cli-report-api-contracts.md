# CLI command and reporter/tracer public contracts (queued)

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Queued after the completed
[CLI define/input lifecycle](cli-lifecycle-contracts.md).

## Capability and source evidence

The lifecycle phase completed option parsing, define/argv identity, input
ownership, actual CLI generation/report behavior and generated execution. The
ledger still carries missing/partial public rows for `Lrama::Command`,
`Lrama::Logger`, `Lrama::Reporter`, `Lrama::Reporter::Profile` and
`Lrama::Tracer` (source `lrama/lib/lrama/{command,logger,reporter,tracer}.rb`
and child files). Existing diagnostics/report phases cover their integrated CLI
and text outputs, not every public constructor/callable contract.

## First actionable task

Audit those rows against the pinned source, then build a paired source/native
collector for the observable public surface: Logger methods and IO ownership;
`Command#read_input`/workflow ordering; Reporter constructor option routing and
`report` ordering; Tracer constructor options, trace routing and
`enable_duration` when disabled. Start with a source-derived Red for the first
real behavioral mismatch found in that corpus. Profile gems (`stackprof`,
`memory_profiler`) and C-template/header paths are not required to execute;
capture complete source/native boundary records for those surfaces and native
`CLI` error/help formatting. Reuse lifecycle fixtures where equivalent rather
than duplicating the option corpus.

## Exit checks

- All remaining `Command`, `Logger`, `Reporter`, `Reporter::Profile` and
  `Tracer` public rows have current evidence, verified completion or an explicit
  partial/intentional-divergence boundary with rationale.
- Complete paired helper/stderr/IO outputs and generated CLI behavior agree in
  both grammar frontends; existing warning/report/CLI suites remain green.
- Scoped Porting verification/check, refreshed ledger export, receipts, plan,
  commit/rebase/push and clean synchronization pass.
- `Context` table/query and `Output` template internals remain in the final
  acceptance review unless a concrete CLI/report dependency requires them.
