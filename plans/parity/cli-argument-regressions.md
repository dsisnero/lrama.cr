# CLI argument regression repair — complete

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Review range:
`6944836..4868b45`, four commits produced after the earlier CLI checkpoint.

## Contracts and repair

The independent review found two regressions introduced by optional-argument
normalization in `src/lrama/option_parser.cr`:

1. Rewriting every `--header=`, `--diagram=` or `--cst=` string inserted NUL into
   required option values and positional filenames after `--`. Source preserves
   these operands literally; real native grammar files could no longer open.
2. Parsing a copy and replacing argv only on success lost partial consumption
   when a later invalid option raised. The earlier native implementation removed
   already-handled options; Ruby also consumes its invalid token, an existing
   native boundary retained explicitly.

`spec/cli_lifecycle_spec.cr` added nine examples before changing production code.
`CRYSTAL_CACHE_DIR=$PWD/.crystal-cache crystal spec spec/cli_lifecycle_spec.cr`
reported 20 examples, four failures and three null-byte errors, then 20 passing
examples after the fix. [Red](../receipts/cli-argument-regressions/red.txt) and
[Green](../receipts/cli-argument-regressions/green.txt) preserve both runs. An
initial compiler-cache permission failure was excluded from behavioral evidence.

The parser now uses stdlib `OptionParser#before_each` to distinguish an explicit
empty optional argument in its handler. It parses the caller array directly;
there is no synthetic token or array copy. The hook receives option tokens,
not required values, and respects option termination and short bundles.

The expanded paired collector has 55 shared complete records (37 fresh parses,
eight reuse scenarios, ten grammar observations). New source-derived cases cover
literal optional-looking operands after `--`, required output values via `-o`,
`--output` and `-vo`, skeleton and report-file values. Fifteen separate boundary
records retain complete error class/message/remaining-argv observations,
including invalid-after-consumption and missing-after-explicit-empty cases.
Native `--cst` behavior is additionally tested without claiming a Ruby equivalent.

## Qualification

`make lint test` passes (223 files; 1,620 examples). `make spec-logos` passes
1,620 examples and generated lexer contracts. `make spec-cli-lifecycle
spec-cli-report` passes the 55 shared/15 boundary option records, 17 actual CLI
workflows/ten CLI boundaries, source C and sixteen native generated parsers, and
70 report/API records/five boundaries. Preflight/inventory passes 1,982 rows with
the unchanged 17 provider warnings. Typed reconciliation completes with its
existing partial structural mapping boundary; it is not behavior proof.

Fresh primary `OptionParser#parse` verification/check is eligible: all three
collectors execute/pass 55 records (165 total). Two option-parser partial rows
have refreshed notes/references at revision 2081; counts are unchanged. The first
verification attempt passed source/native but failed the Logos C linker because
the sandbox denied compiler temporary files. The retry with compiler temporary
file access passed. No failed attempt is counted as behavioral Red or verification.
[Receipts and hashes](../receipts/cli-argument-regressions/README.md) record the
qualification. This repair makes no whole-port completion claim.

The independent review already reran lint/default and Logos suites, inventory,
build/examples, upstream 803 specs, CLI lifecycle/report, declaration execution
and samples at `4868b45`. It inspected the other archived integration results
and verified receipt log hashes, but did not independently rerun all 57 scripts
or certify every residual ledger decision. Reclassification to zero missing rows
is classification evidence; imported ported claims and 1,449 partial rows remain
subject to their documented verification limits.

## Next review phase

Completed in isolated main-based `fix/command-io-ownership` at `1458351`, pushed
and synchronized without merging main or changing this checkout's shared ledger.
[Source contracts, Red/Green, acceptance and concrete queued handoff](https://github.com/dsisnero/lrama.cr/blob/14583517360d5740273bc8c1d8d7c425ff93d95e/plans/parity/command-io-contracts.md).
Lint 223 files, default/Logos 1,626 specs each, 33 verified Porting observations,
IO/lifecycle/report/generated consumers, 17 upstream Command specs and isolated
inventory pass; three reviewed rows remain partial. C1-C6 remain complete here.

The subsequent runtime-name collision phase is published as stacked
`fix/command-class-names` at `ad5e9cb`, with 126 reserved names, 528 typed generated
parses and 396 verified filename observations. [Current review and next probe](https://github.com/dsisnero/lrama.cr/blob/ad5e9cb785e570b467a5e2d95cfd2524b765609e/plans/parity/command-class-names.md).
The declared semantic-type portion is now qualified on stacked
`fix/command-semantic-names` at `de95065`: 44 typed parses, four opaque-code
boundaries and 33 verified observations pass. [Current contracts and integration handoff](https://github.com/dsisnero/lrama.cr/blob/de950654062f444d4fc9bb9f326c3b333558108b/plans/parity/command-semantic-names.md).
All three reviews passed fresh clean acceptance on `chore/command-stack-acceptance`
`bd221e1`: install/build, lint 223, default/Logos 1,644, generated/CLI/params/typed
runtime and fresh SQLite/462 profile observations pass. [Publication blocker and evidence](https://github.com/dsisnero/lrama.cr/blob/bd221e1b9605794f90af27a27da59402c11f3286/plans/receipts/command-stack-integration/README.md).
The initial automatic approval rejection is resolved by the user's explicit
permission. Main advanced by fast-forward to `bd221e1`; publication status is
recorded at `80aa05a`. [Resolved publication receipt](https://github.com/dsisnero/lrama.cr/blob/80aa05ac9b658cd1798fd1551a913c6186b18a88/plans/receipts/command-stack-integration/README.md).
Next is isolated feature synchronization under docs/handoff/generator/MAIN_SYNC.md.
Naming is closed; undeclared prologue code remains caller responsibility.

Original review scope: Command failure/input ownership and output preservation.

1. Inspect `lrama/lib/lrama/command.rb` (`read_input`, `build_grammar`,
   `render_output`) and nearest source Command specs against native
   `src/lrama/command.cr` and `spec/command_contracts_spec.cr`.
2. First action: paired probes for an input IO that raises while reading,
   successful file reads, closed input and grammar parse failure. Preserve full
   status/error/stream state and output-file bytes. Add a Red test only for an
   observed supported-input mismatch; do not invent an ensure-close contract
   (source closes only after a successful read).
3. Integrate invalid grammar and render failure through public Command and CLI,
   both frontends; verify named STDIN remains open and file-backed input ownership
   follows source at the explicit native exception/abort boundary.
4. Exit: source-derived regression tests pass, both CLI/report and relevant
   generated-execution checks pass, lint/test/inventory pass, ledger evidence and
   actionable next phase are updated, then commit/pull/rebase/push and clean sync.

Stop after the requested repair's reviewable handoff; broader completion and the
user-deferred resolver re-audit are not automatically resumed.
