# Historical feature gate checkpoints (complete)

Results retained through the integer-token phase (`d47ba94`, 2026-12-21).
They are scoped evidence, not a whole-port completion claim. Current results live
in [the main plan](../parity.md) and each phase receipt archive.

  `make spec-analysis-reports`: 294 library / 50 exact CLI observations per frontend; eight programs / 40 parses.
  Five source reporter and eight counterexample examples pass; 31 native cases added.
  `make spec-runtime-execution`: 192 native parses / eight programs; six source C hook-trace oracles.
  JSON/SQL/IELR fingerprints match exact pre-phase 9398dfe; release timings/allocations are recorded.
  `make spec-diagnostics`: 106 full library / 34 exact CLI observations; four generated programs × two inputs.
  All 45 unchanged upstream warning examples pass; 127 new native cases cover integrated diagnostics.
  `make spec-empty-warnings`: 80 complete paired snapshots; 45 native cases; four generated executions.
  `make spec-mixed-warnings`: 61 complete paired snapshots; 34 native cases; four generated executions.
  `make spec-token-warnings`: 17 complete message/span/history/dispatch snapshots; 15 native cases.
  `make spec-table-actions`: 32 full matrices/raw tables; 108 generated executions per frontend.
  `make spec-read-follow`: 20 full paired phases / four explicit missing-base boundaries; eight native cases.
  `make spec-kernel-follows`: 20 full paired phase/dependency maps; six native cases.
  `make spec-items`: 32 paired values / four native equality/hash cases; completed tails [] vs source nil.
  `spec-aggregation`: 42 paired / eight native cases; `spec-follow-bitmaps`: 34 paired / five native cases.
  `spec-materialization`: 14 paired / seven native cases; `spec-origins`: 28 full origin/cache/dependency/graph observations
  in both frontends; 12 native cases cover convergence, 2,000 positions and lifecycle.
  `make spec-annotations` matches 26 full API/cache/propagation and IELR graph
  observations in both frontends; 32 native cases and 45 focused source RSpec
  examples cover kernel order, out-of-lane contributions, cycles and cache reuse.
  `make spec-transitions`: 14 full paired observations; 12 native cache/stale-handle/
  split cases; 21 focused source examples. See its completed evidence page.
  `make spec-conflicts` compares 42 complete LALR/IELR count, action-selection,
  report/warning and expectation observations with Ruby in both frontends.
  Native CLI generation gating/error routing and recursive IELR are covered;
  library validation raises ConflictError instead of Ruby SystemExit. Focused
  upstream conflict RSpec passes 51 examples.
  `make spec-rule-values`: 41 full paired observations; native hashing/Item/default
  arrays asserted separately; 24 focused source grammar/trace examples.
  `make spec-feature-flags`: 27 paired / nine CLI observations per frontend; twelve native / three C parses.
  `spec-normalized-rules`: 16 paired observations; twelve native / three C parses.
  `spec-rule-builders`: 39 paired observations; sixteen native / four C parses.
  `spec-type-registry`: 39 shared observations / two formerly divergent snapshots; sixteen native / four C parses.
  `spec-synthetic-tags`: 41 full observations including eight graphs; sixteen native / four C parses.
  `spec-empty-tokens`: 36 shared / two boundaries; thirty-two native / eight C parses.
  `spec-integer-tokens`: 59 shared / four boundaries, six CLI cases; sixteen native / four C parses.
  `make spec-directives`: 426 paired observations, eight native `%lexer` cases and generated execution.
  `make spec-trivia` compares 41 complete observations with Ruby in both frontends,
  bounds seven malformed comments and executes generated commented-LHS programs.
  Normal specs require Python 3 for subprocess timeout guards.
  `make spec-bodies`: 38 paired captures, six native extensions and protected generated execution.
  `make spec-quoting`: 25 paired observations, twelve native selections and generated
  nested/escaped/Unicode execution with both lexer backends.
  `spec-strings`: 61 paired observations and generated escaped-alias execution.
  `spec-params`: five paired raw parameter lists and ten generated executions across lexer backends.
  `spec-normalization`: 29 paired snapshots/frozen boundaries; `spec-characters`: 97 complete paired snapshots.
  `make spec-terminals`: 69 paired identity/metadata/cache/diagnostic/failure snapshots.
  `spec-parameterized-registry`: 21 snapshots, twelve native / three source C parses.
  `spec-parameterized-contracts`: 24 paired snapshots, eight native / two source C parses.
  `spec-auxiliary-code`: 21 scoped snapshots and four native / one source C execution.
  `spec-declaration-code`: 74 paired snapshots, 48 parses / 16 probes; `spec-declarations`: ordered nodes/spans/effects and syntax errors.
  Existing `spec-precedence`, `spec-identity`, `spec-counter`, `spec-actions` and
  `spec-lowering` paired oracles pass. The last includes the direct no-rules
  normalization guard, separately from the now-correct parser syntax errors.
  Bitmap specs retain mutation/algebra/hash/SCC and a 500-step Boolean-array model.
  Release benchmarks and JSON/SQL/IELR fingerprints retain the established Set baseline.
  Focused upstream lexer/Grammar/Parser RSpec passes 281 examples with mise
  Ruby 4.0.10; last full upstream baseline was 803 passing examples (2026-11-28).

## Declaration syntax checkpoint (`a45d77f`)

  Declaration syntax compares 108 message/state observations and 106 CLI cases per frontend,
  with two explicit parameter-language boundaries and five generated executions.
  Upstream lexer/Grammar/Parser RSpec passes 281 examples with mise Ruby 4.0.10.
  Integer/directive/trivia/flag/diagnostic consumer gates are tracked in the phase receipt.
  [Earlier scoped gate results](parity/gate-history.md) retain prior acceptance evidence,
  runtime traces and the last full upstream baseline (803 passing, 2026-11-28).

## Token metadata checkpoint (`886c133`)

  Reference metadata compares 56 paired snapshots and twenty native / five C executions.
  Lowering, mixed-reference, quoting and full runtime-trace gates pass.
  Upstream Lexer/UserCode/RuleBuilder RSpec passes 107 examples with mise Ruby 4.0.10.
  [Earlier scoped gate results](parity/gate-history.md) retain declaration/CLI acceptance,
  prior runtime traces and the last full upstream baseline (803 passing, 2026-11-28).
