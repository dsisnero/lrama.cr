# Full acceptance and ledger closeout (queued)

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Final phase after the queued
[CLI command/reporter/tracer contracts](cli-report-api-contracts.md).

## Scope and first actionable task

Review every remaining in-scope `lib/lrama` missing/partial row, starting with
`Context` table/query getters, `Output` C-template helpers, generated `Parser`
internals and non-CLI command/profile surfaces. Classify supported gaps as real
fixes or documented native boundaries; do not turn structural/discovery counts
into parity claims. Then qualify a clean checkout installation/build, the full
unchanged upstream RSpec suite, both native spec frontends, generated-lexer
modes, CLI/report/generated execution matrices and sample generation.

## Exit criteria

- Residual ledger rows are mapped to current evidence, explicit boundaries or
  intentional divergences; every `ported` row has current verification/
  completion evidence and accurate references.
- Clean install/build and full source/native gates are recorded with commands,
  environment and hashes; public docs/status state the exact delivered scope.
- No unexplained in-scope behavior gap remains; deferred resolver scope stays
  explicitly deferred or resolved only with separate evidence.
