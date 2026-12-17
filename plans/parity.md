# Parity plan — lrama.cr

## Where we are

- **Current focus:** [Phase 4 — tooling/signoff](parity/porting-adoption.md), declaration coverage/transfer blocked:
  verified porting v0.1.3 now discovers the full Ruby scope, constants and lexical tests.
  Reviewed maps allow 1,140 declaration decisions to transfer; the complete test copy accounts
  for all 453 original test decisions. Declaration representation gaps still block adoption.
- **Next up — feature-sized phases:**
  1. Complete [declaration coverage and reviewed full-ledger migration](parity/porting-migration-review.md#acceptance-and-next-capability):
     account for the remaining runtime-eval, setter, class/instance and duplicate surfaces.
  2. Configure SQLite verification/completion and fresh-clone gates after reviewed transfer.
     Retain regex IDs meanwhile; no vendor/dependency update.
  [Phase scopes and exit criteria](parity/feature-phases.md) govern completion.
  Component fixes are internal tasks; continue through the phase acceptance matrix.
  Correctness/runtime remain priorities; Set storage and deferred resolver scope stay.
- **Status by area:**
  - Tooling: v0.1.3 discovery/store checks and test-copy strict import pass;
    154 declaration rows still lack an accepted distinct destination.
    Alys fork and regex-automata allocation fix
    remain installed. Codespan stays pinned around undeclared `uniwidth`.
  - Grammar frontend: Reference source is unchanged; four rows retain ported
    evidence. Precedence and Id/Type contracts have current oracle evidence;
    action binding returns Node::RuleRhs::Action and raw Rule lowering uses Ids.
    Ordered declarations retain source nodes; terminal redeclarations have current
    evidence. Character/code allocation agrees in the native numeric domain; wider
    integer domains, mutable arrays and Root projections remain partial. Escaped
    aliases/tag paths and reference quote/comment exclusions have current evidence;
    body literal/comment capture agrees in supported modes; top-level trivia
    and comment-aware lookahead have bounded paired evidence. Complete directive
    names, suffixes and diagnostics agree across both frontends. Rule equality
    and resolved displays have current evidence; native default arrays remain.
    Destructor binding now gives named selectors priority over tag defaults.
  - State analysis: Set bitmap storage restored; packed storage was a memory
    experiment without an established grammar runtime win. Snapshot predicates,
    content hashes and state lookaheads are preserved. Digraph uses explicit frames
    and handles a 100,000-node chain. Conflict selection/counts and expectation
    diagnostics match scoped Ruby cases. Indexed transitions, stable cache moves
    and single-pass relations are integrated. Distinct annotation paths, indexed
    contributions, compatibility, origins, materialization, follow flow and LA aggregation
    are reconciled within the closeout's explicit native boundaries.
  - Runtime/codegen: integrated execution covers values/locations, midrules, params,
    hooks and recovery; source C template/public APIs remain explicit native boundaries.
  - CLI/reporters: integrated warning/diagnostic phase complete at native boundaries;
    complete report/trace/CLI and IELR/annotation text now has scoped Phase 3 evidence.
- **Pins and scope:**
  - Current: `ruby/lrama v0.8.0-193-g6e5d75d9`, commit
    `6e5d75d9679195e0973e87b7d0736da0dfb6549c` under `lrama/`.
  - Previous: b5eba1e; [archived ledger/probes](parity/baselines/b5eba1e/README.md).
    Old source/test snapshots are recoverable from host commit `4efdafa`.
  - Delta: 205 commits, 214 changed files. All 43 previously reviewed rows are
    accounted for; five ported claims were downgraded. See
    [per-row decisions and delta reports](parity/upstream-upgrade.md#transition-evidence).
  - Current ledger: 226 `ported`, 217 `partial`, 13 `intentional_divergence`,
    and 838 `missing` declarations; 1,294 declarations and 453 test rows total.
    Missing means unaudited, not proven absent. These are not completion percentages.
  - Discovery remains regex over all Ruby under the reference checkout, including
    documentation/examples. No parser, scope, or kind-vocabulary migration occurred.
- **Last checkpoints:** `6f8877c` porting retry; `98a28a0` report phase complete; `205b1c6` runtime; `9398dfe` diagnostics;
  `c9714e6` feature-sized phases; `f3f8f06` implicit-empty diagnostics.
  [The upgrade plan](parity/upstream-upgrade.md#ordered-subsequent-areas) owns the
  completed state-analysis scope; the feature-phase plan owns remaining order. The resolver re-audit guide
  is deferred at user request; existing evidence is retained without new claims.
- **Gates (2026-12-17; build/Logos/Alys retained from report phase):** `make lint` (191 files), `make test` (1,345 examples),
  `make inventory` (1,294 declarations / 453 tests; regex), `make build`,
  `make spec-logos`, and `make spec-alys` pass. These native results prove
  regression integrity, not complete parity with the new reference.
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
  `make spec-directives`: 426 paired observations, eight native `%lexer` cases and generated execution.
  `make spec-trivia` compares 41 complete observations with Ruby in both frontends,
  bounds seven malformed comments and executes generated commented-LHS programs.
  Normal specs require Python 3 for the subprocess timeout guard. Vendor Ruby
  does not hang; its scan-or-error implementation is the native fix contract.
  `make spec-bodies`: 38 paired captures, six native extensions and protected generated execution.
  `make spec-quoting`: 25 paired observations, twelve native selections and generated
  nested/escaped/Unicode execution with both lexer backends.
  `spec-strings`: 61 paired observations and generated escaped-alias execution.
  `spec-params`: five paired raw parameter lists and ten generated executions across lexer backends.
  `spec-normalization`: 29 paired snapshots/frozen boundaries; `spec-characters`: 97 complete paired snapshots.
  `make spec-terminals`: 69 paired identity/metadata/cache/diagnostic/failure snapshots.
  `make spec-declarations`: full ordered nodes/spans/effects, four epilogues and nine error cases.
  Existing `spec-precedence`, `spec-identity`, `spec-counter`, `spec-actions` and
  `spec-lowering` paired oracles pass. The last includes the direct no-rules
  normalization guard, separately from the now-correct parser syntax errors.
  Bitmap specs retain mutation/algebra/hash/SCC and a 500-step Boolean-array model.
  Release benchmarks and JSON/SQL/IELR fingerprints retain the established Set baseline.
  Digraph: six native specs cover order, 10,000/100,000-node graphs and Set identity;
  four source examples pass. The old recursion overflowed at 100,000 nodes.
  Bitmap: nine source examples and four native ordered/truthiness/storage predicate specs pass.
  Resolver: 36 source examples; eight native destructor selection/failure/prepare specs pass.
  Focused current upstream lexer/parser RSpec passes 268 examples with mise
  Ruby 4.0.10; last full upstream baseline was 803 passing examples (2026-11-28).
- **Known differences:** automatic token codes beyond Int32 raise a checked
  OverflowError; Ruby supports larger codes. Declaration/evaluator rows remain partial for native
  numeric domains and Root code/hook projections. Generated params now preserve
  all blocks; native name/type syntax differs from C signatures. Native Rule
  default arrays and unresolved-LHS displays are explicit extensions; its Hash
  follows Crystal value equality. Collection freezing, remaining Rule queries
  and broader resolver/state behavior remain partial or unaudited. Materialization
  returns writable copies of private cached arrays instead of Ruby frozen arrays. Reference
  literal/comment exclusion is complete at its scoped boundary; fixed-mode
  action-body protection now has paired evidence. Top-level
  unterminated trivia and commented rule lookahead now match the pinned source.
  The empty-rule-section gap is resolved; its intake snapshots remain linked
  from the completed declaration guide.
- **Tooling retry (2026-12-17):** verified porting v0.1.3 inventories 1,800 full-scope
  rows: 56 constants and 604 lexical test occurrences included. Runtime RSpec
  limitations remain explicit in 16 provider reports. Reviewed maps leave 154 declaration
  decisions unmatched; a full test copy strictly transfers 595 rows, preserving all 453
  original decisions. No scope is excluded. [Review and remaining gaps](parity/porting-migration-review.md).
  Fresh baseline SQLite audit/export and omission detection pass. Ruby is supported
  through discovery-only reconciliation; callable signatures remain unavailable.
  `make porting-readiness` exits 1 for incomplete declaration transfer; regex stays live.
  [Current evidence/repair workflow](parity/porting-adoption.md); previous snapshots are historical.

## Current work and evidence

- **Complete feature group:** [Grammar diagnostics and CLI warning behavior](parity/grammar-diagnostics.md).
- **Complete feature group:** [Generated parser semantic/runtime behavior](parity/generated-runtime-execution.md).
- **Complete feature group:** [Parser analysis reports and IELR visibility](parity/analysis-reports.md).
- **Active group, declaration coverage blocked:** [tooling/signoff and reviewed porting adoption](parity/porting-adoption.md);
  [scopes, dependencies and exit criteria](parity/feature-phases.md).
- **Completed task notes:** [NameConflicts](parity/name-conflict-warnings.md), within Phase 1.
- **Completed component evidence:** [preserved index](parity/completed-feature-index.md).
- **Deferred:** [Resolver lookup/validation re-audit](parity/resolver-lookup-validation.md).
- **Reports:** [summary](parity/upstream-6e5d75d/summary.json),
  [reviewed rows](parity/upstream-6e5d75d/reviewed-rows.tsv),
  [retired IDs](parity/upstream-6e5d75d/retired-ids.tsv).
- **Profiling/dependencies:** [Alys patch and allocation evidence](../docs/patches/alys-macos.md),
  [dependency pins](../docs/development.md).

## Historical baseline evidence

These b5eba1e snapshots are historical evidence, not current class-level signoff:

- [Declaration contracts](parity/declaration-contracts.md).
- [Precedence usage](parity/precedence.md) and
  [old metadata/constructors](parity/precedence-metadata.md).
- [Initial audit](parity/initial-audit.md) and [completed checkpoints](parity/completed.md).
- [Original roadmap](../plan.md), retained as background only.

## Inventory policy and native choices

The [curated ledger](inventory/ruby_port_inventory.tsv) owns current decisions.
Keep one current `# baseline=` pin and the regex `# kinds=` vocabulary in each
manifest. Rebase surviving IDs, preserve evidence separately, and audit changed
claims; never regenerate over the curated ledger. `make inventory` checks scope,
references, drift, and plan size, not behavioral equivalence.

Crystal parser output and `Lrama::Runtime` replace upstream C output. Bitmap
storage uses `Set(Int32)`; raw integer bitmap arguments and
arbitrary-size native positions are not exposed. Native integer/Struct/API limits
need scoped evidence and explicit decisions before any whole-class parity claim.
Wider integer domains, nil-symbol diagnostics and collection freezing remain gaps;
[the upgrade plan](parity/upstream-upgrade.md) owns their resolution order.
