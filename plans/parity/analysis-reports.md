# Parser analysis reports and IELR visibility — complete

Phase 3 completed 2026-12-16 against ruby/lrama
`v0.8.0-193-g6e5d75d9` (`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).
The reference checkout, dependencies, state algorithms and regex IDs are unchanged.

## Capability and fixes

The aggregate reporter now emits the source IELR isocore report between grammar
and state reports. It lists sorted incoming transitions, kernel lookahead
differences and dominant contributions explaining splits, including syntax-error
contributions. A transient incoming index is cleared on completion and IO failure.
Annotation text includes token names, action/item text and ordered contribution
positions. Item rendering uses Crystal's `to_s(io)` protocol so interpolated
counterexample and annotation text preserves the source display.

CLI `--report=ielr` and `all` reach the new reporter. Repeated report flags
accumulate, `none` resets the selection, and a final empty selection suppresses
the default report file. Explicit report files still receive the core state
report with `none`, as in source. Default report paths remove the grammar's last
extension. Deterministic grammar/action traces run in the command workflow;
repeated trace flags retain the source's last-selection behavior.

Complete counterexample reports exposed three dependencies: the timeout wrapper
lost block results through an untyped fiber callback; native immutable strings
were not written back into derivation rows; and equal-valued duplicate productions
were matched without their rule IDs. The generic block return, row assembly and
transition rule-ID comparison now preserve nonempty paths and complete text.
No state-construction algorithm or deferred resolver audit was reopened.

## Shared acceptance

Run `make spec-analysis-reports`. Source and native probes compare complete
JSON-encoded text, without filtering or textual normalization:

- Nine grammars in LALR and IELR cover split cores, predecessor origins,
  contribution filtering, nonassoc errors, Unicode aliases/unused symbols,
  shift/reduce and reduce/reduce conflicts, midrules/empty rules and equal-valued
  duplicate rules. Source IELR cases derive from the pinned reporter fixtures
  and integration grammar; `split.expected` preserves its complete report.
- **294 library observations per frontend** include seven report profiles,
  counterexample reports on three conflict grammars, annotation text and eight
  deterministic trace selections. Repeated rendering must be identical and all
  action/goto/default/rule table vectors must remain unchanged after reports.
- **50 CLI workflows per frontend** compare selections, paths, status, complete
  stdout/stderr, both possible report files and parser replacement. They cover
  repeated/reset flags, explicit files, trace selection and failed expectations.
  Invalid native options separately preserve preexisting parser/report files.
- **Eight generated programs / 40 parses** span both algorithms, grammar
  frontends and generated lexer backends. Every reported state ID must correspond
  exactly to the generated state count. Classic LR(1)-but-not-LALR cases accept
  all four valid inputs under IELR, two under LALR, and reject an invalid input.
  Generated source and complete reports must also match between frontends.

Native specs add 31 cases (30 report cases and a timeout result/exception case),
strengthen the existing counterexample assertion, and exercise disabled/no-split
reports, repeat calls, IO failure cleanup and table invariance. Five unchanged
upstream reporter examples pass. Eight unchanged source counterexample examples also pass.
Final common gates are recorded in the main plan. Scratch artifacts stay under
`temp/analysis-reports/` and `temp/analysis-reports-cli/`; the target accepts `RUBY`
and prefers installed mise Ruby. Run Crystal integration targets sequentially.
The configured `.agents` skill path is absent on this host; the final inventory
gate uses the supported `PARITY_SKILL_DIR=$HOME/.codex/skills/cross-language-crystal-parity`
override and reports the effective regex backend. Phase 4 owns tooling adoption.

## Inventory and boundaries

Rendering helpers have scoped prepared-graph evidence; aggregate reporter,
constructor, option/command and counterexample rows remain partial where native
APIs differ. Nested source trace components map to the native monolithic tracer.
The inventory does not promote arbitrary malformed/mutated graphs or whole
analysis classes from successful report examples.

- Native supports both source library `only_explicit` and its existing
  `only_explicit_rules` alias. The pinned Ruby CLI wires the latter key while its
  tracer reads the former, making that CLI flag ineffective. The native working
  alias is retained and tested separately; the paired CLI corpus excludes it.
- Source Terms uses `each` where native flattens reduction lookaheads. Prepared
  corpus output agrees because those terminals also occur in transitions;
  synthetic lookahead-only mutated graphs are outside the claim. Terms remains
  partial. Precedence missing-symbol exceptions retain native wording.
- Reporter/Tracer aggregate constructors take native Hash options, and component
  constructors use typed flags. Native lookaheads/bitmaps and getter/value APIs
  replace source integer bitmaps, writable bindings and object identity.
- Deterministic traces are compared; profiling, elapsed wall-clock output and
  global duration routing are not signed off by this matrix. Native cooperative
  fiber timeouts are not a claim of Ruby preemptive Timeout semantics or exhaustive
  cumulative-limit behavior. Broader counterexample search APIs remain partial.
- Generated C bodies/header paths and native Crystal bodies differ deliberately;
  CLI probes compare output replacement, reports and traces, not generated bodies.

The next coherent group is [Phase 4 — tooling and evidence signoff](feature-phases.md#phase-4--parity-tooling-and-evidence-signoff-active-separate-migration).
Regex remains authoritative pending a separately reviewed migration.
