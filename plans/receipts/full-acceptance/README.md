# Full acceptance and ledger closeout evidence

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Completed 2026-12-22.
This archive closes [the full acceptance phase](../../parity/full-acceptance-closeout.md).

## Residual inventory review

Every one of the 1,982 ledger occurrences was reviewed through Porting at
revision **2079**; **missing is 0**:

- **244 `ported`** retain prior verified evidence.
- **1,449 `partial`** retain a native implementation reference and explicit
  typed/backend/test-reference boundaries; the 604 upstream RSpec test occurrences
  are represented by the unchanged upstream suite (803 examples) and native suites.
- **248 `intentional_divergence`**: 231 replaced internals from this review (C
  Context/Output/ERB helpers, Racc parser internals and package version) plus the
  17 prior documented divergences (profile gems, bitmaps, state-item identity).
- **41 `skipped`** are the reference documentation parser example under
  `lrama/doc/development/compressed_state_table/parser.rb`.

The classification rationale is in
[residual API boundaries](../../parity/residual-api-boundaries.md), and the
machine-readable summary with directory/kind breakdown is
[residual-review.json](residual-review.json). No blanket status changes were
used; each row was updated through Porting and exported to
`plans/inventory/ruby_baseline.json`.

## Recorded Red and Green

1. **Stale tracked example parser.** `make build-examples` failed because
   `examples/sql_parser.cr` lacked `has_locations?`; see
   [Red example parser](red-example-parser.txt). Regenerating the tracked parser
   restored the build and the final `make build-examples` passes
   ([log](logs/build-examples.txt)).
2. **Nullable token locations in audit scripts.** Three collectors did not compile
   after nullable location support; see [Red audit script](red-audit-script.txt).
   `scripts/audit/action_body_lexing.cr`, `grammar_projections.cr` and
   `lexer_strings_tags.cr` now raise on missing locations. The compile sweep passes
   ([log](logs/script-compile-sweep.txt)) and all three integration scripts pass.
3. **Stale EOF-repair declaration expectation.** The integration run exposed a
   fixture diff on empty input; see [Red declaration code](red-declaration-code.txt).
   A direct C program generated and compiled with the pinned Ruby lrama confirmed
   that EOF inserts the missing token pair and yields `value=11/23`, status 0 (syntax
   diagnostic retained). `spec/fixtures/declaration_code/native.expected` was
   corrected; the complete [declaration integration log](logs/integration-declaration_code.txt)
   now passes 74 observations, 48 parses and 16 repair probes.

The two initially failing integration scripts (`declaration_code`,
`linked_diagrams`) were rerun after fixes; [linked diagrams log](logs/integration-linked_diagrams.txt)
also passes. The final [integration matrix](logs/integration-results.txt) records
57/57 PASS.

## Final gates (2026-12-22)

All commands below passed; [gates.json](gates.json) records every log path and
SHA-256. Archived logs are under `logs/`.

| Gate | Result |
| --- | --- |
| `make lint` | 223 files inspected, 0 failures |
| `make test` | 1,611 examples, 0 failures, 0 errors, 0 pending |
| `make spec-logos` | 1,611 examples plus generated lexer contracts pass |
| `make spec-alys` | Alys traced lrama successfully: 1,454 events; JSON, pprof and folded stacks verified |
| `make build` | dependencies satisfied; `lrama` built |
| `make build-examples` | built all examples |
| `make samples-all` | Crystal and Ruby C sample binaries completed |
| Full upstream RSpec | 803 examples, 0 failures (isolated Git config, mise Ruby 4.0.10) |
| `make porting-worklist` | reconciliation/worklist emitted; 17 source provider warnings unchanged |
| `make inventory` | SQLite inventory passed (1,982 rows; source pin/digest, references and export match) |
| Integration matrix | 57/57 scripts pass in both frontends/generated-lexer modes |
| Audit compile sweep | every `scripts/audit/*.cr` compiles |

## Clean-checkout qualification

A fresh clone of implementation commit `bf4a3ed6ad56eb49e8bb305aa11736c22d676cfa`
was created outside the working tree (`git clone --no-hardlinks`, with submodules
initialized from their pinned local gitdirs) and passed, in order:
`make install`, `make build`, `make lint` (223 files), `make test` (1,611
examples), `make spec-logos` (1,611 examples plus generated lexer contracts),
`make build-examples`, `make samples-all` (Crystal and Ruby C binaries), and
`make inventory-preflight` / `make inventory` (1,982 rows). The complete
transcript is archived as [logs/fresh-clone.txt](logs/fresh-clone.txt), with its
commit and hash recorded in [gates.json](gates.json); the final fresh result was
`FRESH_CHECK_PASS commit=bf4a3ed6ad56eb49e8bb305aa11736c22d676cfa`.

## Remaining explicit boundaries

The delivered scope replaces Ruby/C template and Racc internals with the Crystal
frontend, `TableBuilder`, `GrammarParser`, `Generator::Crystal`, ECR templates and
`Profiler`. C/Crystal output/header text, TTY/error/help wording, optional Ruby
profile gems, arbitrary Ruby integer/collection mutability, source RSpec identity
versus native suites, and the deferred resolver lookup/validation re-audit remain
documented native boundaries retained without new claims.
