# CLI define values and input lifecycle (active)

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). The current code is an
**intermediate Green checkpoint**, not a closed phase. Do not advance the queue.
[Durable checkpoint evidence](../receipts/cli-lifecycle-checkpoint/README.md).

## Reset handoff — start here

Last fully closed/synchronized phase: counterexample contracts, `adbfcd9`.
This checkpoint contains the CLI implementation/tests described below. Confirm
HEAD/status instead of reconstructing from chat. No CLI ledger decisions or new
verification/completion profile have been created; canonical revision remains
221 (233 ported / 323 partial / 13 divergence / 1,413 missing).

Current gates: `make lint` 215 files, `make test` 1,594 examples, 14 focused
CLI/option specs and `make inventory` pass. The seventeen discovery-provider
warnings are unchanged. Full phase acceptance is still pending.

**First next action:** create paired source/native option and lifecycle collectors
from `lrama/lib/lrama/option_parser.rb`, `options.rb`, `command.rb` and nearest
`lrama/spec/lrama/option_parser_spec.rb`. Compare complete ordered define entries
with `to_a` (JSON object keys would erase nil-versus-empty key distinctions),
mutated argv, option/define identities, grammar aliasing and file/STDIN ownership.
Then carry the same cases through actual CLI generation and execution. Keep
invalid-call/help/debug/header/skeleton/native-extension boundaries explicit.

## Implemented and proven Red/Green

- `Options#define` and `Grammar#define` use `Hash(String?, String?)`.
- Each -D argument is split once at the first equals sign. Bare values remain
  nil; explicit trailing equals remains an empty string; commas stay literal in
  keys/values. Empty `--define=` is `[nil,nil]`, whereas `--define==value` has an
  empty-string key. Source probes and assertion Reds are archived.
- GrammarParser shares the canonical nullable define Hash, so `%define` edits
  reach the supplied options and later caller edits reach the grammar. This has
  its own identity Red. Narrower Crystal Hash argument types retain a compatibility
  conversion/copy; do not falsely claim identity for that adapter.
- Reused OptionParser retains the source input reference on named-STDIN selection,
  rather than resetting it to STDIN. Its own Red and source probe are archived.
  Fresh parsers still begin with STDIN. This unusual source behavior is intentional;
  caller ownership/closed-stream cases must be documented and characterized.
- Reused option/define identity, insertion order, repeated overrides and consumed
  argv are tested. Existing bare-value and comma-split assertions in option and
  diagnostics specs were corrected to the actual source contracts, not removed.

Files: `src/lrama/options.cr`, `option_parser.cr`, `grammar.cr`, `grammar_parser.cr`;
`spec/cli_lifecycle_spec.cr`, `option_parser_spec.cr`, `diagnostics_spec.cr`.
The eight new focused contracts are Green; existing native suites pass.

## Ordered remaining work and exit checks

1. Add source/native fixtures and collectors covering defaults, bare/empty/nil-key,
   literal comma/equals/Unicode values, duplicate keys/order, parser reuse and
   caller-supplied canonical Hash identity. Characterize full option data, derived
   report/header names, open/read/close state and retained input references.
2. Add actual CLI cases, including `--define=lr.type=ielr,custom=value`: source
   treats that as one literal value and stays LALR. Compare status, complete
   stdout/stderr, output/report existence and language-specific projections.
   Pair file and named-STDIN runs; ensure STDIN is not closed. Preserve source
   generation/report/warning ordering and output preservation on errors.
3. Compile/execute source C and Crystal parser cases across both grammar frontends
   and generated lexer modes, with LALR/IELR distinctions observable in parse
   results. Existing `spec/fixtures/analysis_reports/native.y` and report scripts
   supply the classic acd/bce/ace/bcd/acc state-splitting fixture. Source code cannot
   directly consume the native `%lexer`/Crystal epilogue: pair the target syntax.
4. Run `make spec-feature-flags`, `make spec-diagnostics`, `make spec-analysis-reports`
   and relevant generated-runtime checks. Search old comma-split assumptions with
   `rg -n -- '--define=.*,' spec scripts docs Makefile`; update only from direct
   source evidence. Run both full suites, lint, build/Alys and inventory.
5. Create a scoped Porting workflow for the actual source OptionParser parse/
   parse_by_option_parser and affected Options/Grammar rows. Capture complete
   observed payloads, not structural/source-only discovery as runtime proof.
   Mutate/export through Porting, reverify/check, archive receipts and preserve
   native boundaries. Do not reuse the Counterexample workflow for CLI claims.
6. Review residual public API/state/report and clean-install/full-source-suite
   acceptance against the goal roadmap. Write concrete next phases before closing
   this one; update Where we are/Next up, review the diff, commit/rebase/push and
   verify clean synchronization. An intermediate checkpoint does not close a phase.

## Resume commands and environment

Read `plans/parity.md` first, then this file; keep completed plans unloaded unless
needed. Use the canonical porting-parity and Crystal skills. The code-reading MCP
previously rejected private-source export; ordinary local file reads remain usable.
Do not update dependencies/submodules just to resume.

```bash
export PORTING_BIN=/Users/dominic/.codex/worktrees/ruby-discovery/porting/bin/porting
export PORTING_GRAMMAR_DIR="$HOME/.cache/porting/v0.1.3/darwin-aarch64/grammars"
make inventory-preflight
make lint
make test
make inventory
CRYSTAL_CACHE_DIR=.crystal-cache/flags-spec crystal spec spec/cli_lifecycle_spec.cr spec/option_parser_spec.cr
```

Scratch files are in `temp/cli-lifecycle/`. Durable Reds/source probes and gate
hashes are in the linked checkpoint archive, so resetting chat does not lose the
behavioral evidence. Continue this full CLI capability before final acceptance.
