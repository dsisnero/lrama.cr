# Full acceptance and ledger closeout — historical scoped acceptance

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Completed 2026-12-22.

## Subsequent independent review

The review of `6944836..4868b45` reproduced two CLI argument regressions despite
these passing gates. [Repair and follow-up](cli-argument-regressions.md) records
current evidence. This archive records the gates run at closeout; classification
of every row and a passing source suite do not establish native equivalence for
all partial rows or imported historical completions. The independent review does
not certify the entire port or every residual boundary.

## Delivered scope

The Crystal port implements the supported grammar/frontend, declaration,
state-analysis, counterexample, report, CLI, diagram and generated-runtime
capability with source-derived paired evidence across both grammar frontends and
both generated-lexer modes. Native Crystal output, `TableBuilder`, `GrammarParser`,
`Generator::Crystal` and `Profiler` replace source C templates/Racc/C context and
optional Ruby profile gems.

Residual review classified every remaining `lib/lrama`, `spec/` and `doc/`
occurrence through Porting: **missing 0** at revision **2079** with canonical
counts **244 ported / 1,449 partial / 248 intentional_divergence / 41 skipped**.
The classification and rationale are recorded in
[residual API boundaries](residual-api-boundaries.md): all 604 upstream test
occurrences link to the passing 803-example upstream suite and native suites;
41 documentation example rows are skipped; 231 missing rows became explicit
intentional divergences (C context/output/ERB, Racc parser internals, package
version); all other residual rows are partial with native implementations,
phase evidence and explicit typed/backend boundaries documented. These classifications require further feature-level verification before they
can support a whole-port completion claim.

## Acceptance fixes and gates

- Re-generated the tracked `examples/sql_parser.cr` after `make build-examples`
  exposed a stale generated parser missing the runtime `has_locations?` contract
  (recorded Red -> Green).
- Narrowed optional token locations in `scripts/audit/action_body_lexing.cr`,
  `grammar_projections.cr` and `lexer_strings_tags.cr`; the compile sweep and all
  integration scripts now pass.
- Reconciled the stale EOF-repair expectation in
  `spec/fixtures/declaration_code/native.expected` with a direct source C run:
  empty input inserts both missing tokens and yields `value=11/23`, status 0 after
  the semantic-values repair fix, while diagnostic syntax output is retained.
- Removed untracked example/sample build artifacts after qualification; source
  submodules and dependency pins remain unchanged.
- Gates: `make lint`, default/Logos native suites (1,611 examples), all 57
  integration scripts, full upstream RSpec (803 examples, isolated Git config),
  `make build`, `make build-examples`, `make samples-all`, `make spec-alys`,
  `make porting-worklist`, and `make inventory` pass; the 17 source discovery
  provider warnings remain the known baseline. Fresh-clone installation/build
  and sample execution are recorded in
  [the full acceptance receipt](../receipts/full-acceptance/README.md).

## Remaining explicit boundaries

C/Crystal output and header/ERB context APIs, source Racc parser internals,
Ruby profile-gem modules, TTY/error/help wording, arbitrary Ruby integers and
collection freezing/mutability, optional Ruby test identity versus native suites,
and the deferred resolver lookup/validation re-audit remain documented native
boundaries retained without new claims. The full-source acceptance proves the
scoped delivered capability and complete ledger review, not textual equivalence
of intentionally replaced C/template internals.
