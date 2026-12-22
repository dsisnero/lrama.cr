# CLI command, logger, reporter and tracer public contracts — complete

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Completed 2026-12-22 after the
[CLI define/input lifecycle](cli-lifecycle-contracts.md).

## Capability

- `Lrama::Command` now exposes the source workflow API (`initialize(argv)`,
  `run`, `read_input`, `build_grammar`, `merge_stdlib`, `prepare_grammar`,
  `compute_status`, `render_reports`, `render_diagram`, `render_output`,
  `format_error_message`, command constants) and `Lrama::CLI.run` delegates to
  it. Successful runs return nil, close file inputs, retain STDIN, preserve
  existing output on render/validation failures, and execute the source method
  order. The private method set is adapted to native Crystal tables/runtime.
- `Lrama::Logger` methods match source output, caller-owned IO ownership and
  returned stream identity; all five methods have verified completion evidence.
- `Lrama::Reporter` accepts source-style keyword options in addition to the
  existing Hash adapter; option routing/order and report return value match
  source (`states.states`). `Reporter::States#report` returns the reported state
  array.
- `Lrama::Tracer` accepts keyword options in addition to the Hash adapter, keeps
  the working native `only_explicit_rules` alias while source `only_explicit`
  semantics remain exact, and composes the five public source sub-tracers:
  `Actions`, `Rules`, `OnlyExplicitRules`, `Closure` and `State`. Each subclass
  constructor/trace contract and disabled `enable_duration` behavior is verified;
  all five subclass constructors have completion evidence.

## Shared acceptance

`make spec-cli-report` passes 70 complete shared observations per grammar
frontend and five explicit per-language boundary records:

- 26 Reporter profiles over conflict/IELR grammars (including `states`, unknown
  keys and combined reports) verify option routing, complete report text, return
  identity and report ordering.
- 18 Tracer profiles and 17 direct sub-tracer cases verify routing, unknown
  keyword ignoring, closure/state/list-append output and grammar/action traces.
- Logger output/return identity, duration-disabled return/enable flags and four
  Command workflow cases (file, report+diagram, named STDIN, no-stdlib) capture
  complete events, outputs and report text with STDIN retained and file inputs
  closed.
- Boundaries preserve direct `Tracer` `only_explicit_rules` alias behavior,
  absent `Reporter::Profile` gem modules, source `SystemExit` versus native
  `States::ConflictError` on Command conflicts, and source header success versus
  native explicit header error. Existing CLI help/error boundaries remain linked
  from the lifecycle phase.
- Focused specs cover Command workflow/order, output preservation, Reporter/
  Tracer keyword APIs, Logger returns and each public sub-tracer. Full native
  specs and source/native/Logos collector receipts pass.

## Ledger and boundaries

Revision **358** review updates 117 Command/Logger/Reporter/Profile/Tracer
non-namespace rows: ten methods complete to `ported` (five Logger methods and
five tracer sub-tracer constructors), four optional profile-gem methods are
explicit `intentional_divergence` (native `Profiler.run` and GC/time summaries
replace Ruby `stackprof`/`memory_profiler`), and remaining partial rows carry
current notes/references. Canonical ledger: 244 `ported`, 363 `partial`, 17
`intentional_divergence`, 1,358 `missing`. Fresh source/native/Logos verify,
check and completion receipts are archived in
[the CLI report receipts](../receipts/cli-report/README.md).

Explicit boundaries: source C template header/output and TTY error styling,
native Crystal output, optional profile gems, source Ruby `.read` versus native
`gets_to_end`, native Hash positional adapters and `Command` error exceptions,
native Reporter/Tracer typed options, source Terms `each` lookahead quirk,
independent counterexample/state partial boundaries, and scheduler-specific
duration formatting/timing. The resolver re-audit stays deferred; the remaining
[full acceptance and ledger closeout](full-acceptance-closeout.md) is next.
