# Parity plan — lrama.cr

## Where we are

- **Goal:** [complete the port](parity/port-completion.md), with gates and commit/sync after each phase.

- **Current focus:** [Integer-token values](parity/integer-token-values.md), complete:
  stored numeric values, lexer decoding, numeric directives and checked native boundaries.
- **Next up — feature-sized phases:**
  1. [Declaration syntax errors](parity/declaration-syntax-errors.md), queued:
     Red bare-identifier rejection, then expected arguments/EOF and nested consumers.
     Resolver re-audit stays deferred; retain existing selection evidence.
  [Completed phase scopes](parity/feature-phases.md) retain earlier integration work.
  Correctness/runtime remain priorities; Set storage and deferred resolver scope stay.
- **Status by area:**
  - Tooling: Chiasmus `601b89e` / Porting `a310f07` fix declaration coverage;
    full reviewed imports, evidence completion, fresh-clone bootstrap and rejection
    matrix pass; SQLite is canonical.
    Alys fork and regex-automata allocation fix
    remain installed. Logos main is locked to `42318ee`; Codespan retains its passing pin.
  - Grammar frontend: Reference source is unchanged; four rows retain ported
    evidence. Precedence and Id/Type contracts have current oracle evidence;
    action binding returns Node::RuleRhs::Action and raw Rule lowering uses Ids.
    Ordered declarations retain source nodes; terminal redeclarations have current
    evidence. Character/code allocation agrees in the native numeric domain; wider
    integer domains and mutable arrays remain partial. Root hook/code projections
    retain source tokens/wrappers; code declarations retain canonical mutable records. Escaped
    aliases/tag paths and reference quote/comment exclusions have current evidence;
    body literal/comment capture agrees in supported modes; top-level trivia
    and comment-aware lookahead have bounded paired evidence. Complete directive
    names, suffixes and diagnostics agree across both frontends. Rule equality
    and resolved displays have current evidence; native default arrays remain.
    Destructor binding gives named selectors priority over tag defaults. Source
    file/span APIs have 55 complete paired observations; token APIs have 67 paired
    and three boundary observations, with source octal conversion. Native bounds stay explicit.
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
    complete report/trace/CLI and IELR/annotation text has scoped Phase 3 evidence.
    Linked SVG diagram navigation now has eight paired cases per frontend and
    eight generated parses; four native API rows remain partial.
- **Pins and scope:**
  - Current: `ruby/lrama v0.8.0-193-g6e5d75d9`, commit
    `6e5d75d9679195e0973e87b7d0736da0dfb6549c` under `lrama/`.
  - Previous: b5eba1e; [archived ledger/probes](parity/baselines/b5eba1e/README.md).
    Old source/test snapshots are recoverable from host commit `4efdafa`.
  - Delta: 205 commits, 214 changed files. All 43 previously reviewed rows are
    accounted for; five ported claims were downgraded. See
    [per-row decisions and delta reports](parity/upstream-upgrade.md#transition-evidence).
  - Canonical ledger: 233 `ported`, 302 `partial`, 13 `intentional_divergence`,
    1,434 `missing` rows; 1,982 occurrences including 604 lexical test rows.
    Missing means unaudited, not proven absent. These are not completion percentages.
    Original regex ledgers (1,294 declarations / 453 tests) and provenance remain
    frozen history; reviewed occurrence identities are now live.
- **Last checkpoints:** `6c52aa9` Empty tokens; `7b07030` synthetic tags; `ce51657` types.
  [Earlier checkpoint history](parity/feature-phases.md#checkpoint-history).
  [The upgrade plan](parity/upstream-upgrade.md#ordered-subsequent-areas) owns the
  completed state-analysis scope; the feature-phase plan owns remaining order. The resolver re-audit guide
  is deferred at user request; existing evidence is retained without new claims.
- **Gates (2026-12-21):** `make lint` (206 files), `make test` (1,437 examples),
  `make inventory` (1,982 rows; native discovery / SQLite), `make build`,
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
- **Known differences:** automatic token codes beyond Int32 raise a checked
  OverflowError; Ruby supports larger codes. Declaration/evaluator rows remain partial for native
  numeric domains and other native root record projections. Generated params preserve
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
- **Tooling integration (2026-12-19):** strict reviewed transfer preserves every
  original decision; [exact rebuild evidence](parity/porting-discovery-rebuild.md).
  `make porting-readiness` and adoption acceptance pass. Both real Counter
  collectors execute nine cases / 36 values; verification, completion and fresh
  cloning pass. Omission, missing reference, source/target staleness, behavior
  corruption and declaration/body-only drift reject. [Receipts](receipts/counter/README.md).
  `make inventory` now bootstraps SQLite and checks source pin/cleanliness,
  discovery, references and full export equality. Imported statuses stay historical;
  fresh stores must reverify before completion. Ruby callable/runtime coverage
  remains unavailable. [Daily commands and environment](../docs/porting.md).

## Current work and evidence

- **Complete feature group:** [Programmatic registry edits](parity/parameterized-registry-projections.md).
- **Complete feature group:** [Parameterized rule contracts](parity/parameterized-rule-contracts.md).
- **Complete feature group:** [Auxiliary code projections](parity/auxiliary-code-projections.md).
- **Complete feature group:** [Declaration code contracts](parity/declaration-code-projections.md).
- **Complete feature group:** [Lexer-token public contracts](parity/lexer-tokens.md).
- **Complete feature group:** [Grammar-root code/hook projections](parity/grammar-projections.md).
- **Complete feature group:** [Source files, spans and diagnostics](parity/source-locations.md).
- **Complete feature group:** [Linked grammar diagrams](parity/linked-diagrams.md).
- **Complete feature group:** [Grammar diagnostics and CLI warning behavior](parity/grammar-diagnostics.md).
- **Complete feature group:** [Generated parser semantic/runtime behavior](parity/generated-runtime-execution.md).
- **Complete feature group:** [Parser analysis reports and IELR visibility](parity/analysis-reports.md).
- **Complete feature group:** [tooling/signoff and reviewed porting adoption](parity/porting-adoption.md);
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

These b5eba1e records are historical, not current class-level signoff:
[declarations](parity/declaration-contracts.md), [precedence](parity/precedence.md),
[metadata](parity/precedence-metadata.md), [initial audit](parity/initial-audit.md),
[checkpoints](parity/completed.md), and [original roadmap](../plan.md).

## Inventory policy and native choices

The [committed JSON export](inventory/ruby_baseline.json) seeds the ignored
canonical SQLite store. Porting owns revision-checked decisions and export;
new `ported` claims require real verification and completion. Original TSVs,
regex vocabulary and provenance remain frozen migration history. Preserve their
source pin; use reviewed store migration on an upstream bump. Inventory checks
source cleanliness/pin, discovery drift, references, export equality and plan
size; it does not establish behavioral equivalence. [Workflow](../docs/porting.md).

Crystal parser output and `Lrama::Runtime` replace upstream C output. Bitmap
storage uses `Set(Int32)`; raw integer bitmap arguments and
arbitrary-size native positions are not exposed. Native integer/Struct/API limits
need scoped evidence and explicit decisions before any whole-class parity claim.
Wider integer domains, nil-symbol diagnostics and collection freezing remain gaps;
[the upgrade plan](parity/upstream-upgrade.md) owns their resolution order.
