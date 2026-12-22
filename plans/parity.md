# Parity plan — lrama.cr

## Where we are

- **Goal:** [complete the port](parity/port-completion.md), with gates and commit/sync after each phase.

- **Current focus:** [CLI define values and input lifecycle](parity/cli-lifecycle-contracts.md), active:
  bare -D nil/empty distinctions, literal values, option/argv identity and IO ownership.
- **Next up — feature-sized phases:**
  1. [CLI define/input lifecycle](parity/cli-lifecycle-contracts.md), active:
     Eight define/identity/input contracts are Green; next add paired options/lifecycle
     collectors and actual CLI/generated execution per the reset handoff.
     Full acceptance and remaining state/report/API review stay in the goal roadmap.
     Resolver re-audit stays deferred; retain existing selection evidence.
  [Completed phase scopes](parity/feature-phases.md) retain earlier integration work.
  Correctness/runtime remain priorities; Set storage and deferred resolver scope stay.
- **Reset checkpoint — CLI phase still active:** default suite 1,594, lint 215 files,
  14 focused specs and inventory pass. CLI ledger remains revision 221; full source/
  Logos/CLI/generated qualification is pending. Read the
  [exact reset handoff](parity/cli-lifecycle-contracts.md#reset-handoff--start-here).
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
    and resolved displays have current evidence; sparse RHS fields now preserve nil.
    Destructor binding gives named selectors priority over tag defaults. Source
    file/span APIs have 55 complete paired observations; token APIs have 67 paired
    and three boundary observations, with source octal conversion. Reference metadata
    now preserves nil/false/true with 56 paired observations. Native bounds stay explicit.
  - State analysis: Set bitmap storage restored; packed storage was a memory
    experiment without an established grammar runtime win. Snapshot predicates,
    content hashes and state lookaheads are preserved. Digraph uses explicit frames
    and handles a 100,000-node chain. Conflict selection/counts and expectation
    diagnostics match scoped Ruby cases. Indexed transitions, stable cache moves
    and single-pass relations are integrated. Distinct annotation paths, indexed
    contributions, compatibility, origins, materialization, follow flow and LA aggregation
    are reconciled within the closeout's explicit native boundaries. Counterexample paths
    retain nil/array identity, missing-search examples, stored/projection query distinctions
    and independent caches with full source-derived graph/tree/report evidence.
  - Runtime/codegen: native generation compiles and executes real Crystal parsers.
    Integrated execution covers values/locations, midrules, params,
    hooks and recovery. Declared AST/object/struct values now use a typed semantic
    channel; existing primitive runtime interfaces remain supported.
    Source C template/public APIs remain explicit native boundaries.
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
  - Canonical ledger: 233 `ported`, 323 `partial`, 13 `intentional_divergence`,
    1,413 `missing` rows; 1,982 occurrences including 604 lexical test rows.
    Missing means unaudited, not proven absent. These are not completion percentages.
    Original regex ledgers (1,294 declarations / 453 tests) and provenance remain
    frozen history; reviewed occurrence identities are now live.
- **Latest phase:** [Counterexample paths/derivations](parity/counterexample-contracts.md), complete.
- **Last checkpoints:** `4e43127` sparse rules; `be42ee6` semantic values; `a73e20a` projections.
  [Earlier checkpoint history](parity/feature-phases.md#checkpoint-history).
  [The upgrade plan](parity/upstream-upgrade.md#ordered-subsequent-areas) owns the
  completed state-analysis scope; the feature-phase plan owns remaining order. The resolver re-audit guide
  is deferred at user request; existing evidence is retained without new claims.
- **Last completed phase gates (2026-12-22 UTC):** `make lint` (214 files), `make test` (1,586 examples),
  `make inventory` (1,982 rows; native discovery / SQLite), `make build`,
  `make spec-logos`, `make spec-alys` and `make porting-worklist` pass.
  Counterexample contracts compare 93 full shared records and ten exact backend
  invalid-query records across both frontends. Fresh verify/check is eligible at
  revision 221 for 103 records per collector; thirteen decisions remain partial.
  Report/CLI acceptance passes 294 observations and 50 workflows per frontend;
  eight generated programs connect reported states to 40 parse outcomes.
  Nearest upstream counterexample/Node RSpec passes eight examples.
  [Counterexample receipts](receipts/counterexample-contracts/README.md) retain Reds/Green,
  complete payloads, source-only limits and native boundaries.
  [Sparse receipts](receipts/sparse-rules/README.md),
  [semantic receipts](receipts/semantic-values/README.md) and
  [earlier gates](parity/gate-history.md) retain prior runtime/CLI acceptance.
  The last full upstream baseline is 803 passing (2026-11-28); current scoped
  native/discovery gates do not prove complete parity with the new reference.
- **Known differences:** automatic token codes beyond Int32 raise a checked
  OverflowError; Ruby supports larger codes. Declaration/evaluator rows remain partial for native
  numeric domains and other native root record projections. Generated params preserve
  all blocks; native name/type syntax differs from C signatures. Native Rule
  unresolved-LHS displays are explicit extensions; its Hash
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
- **Complete feature group:** [Counterexample paths/derivations](parity/counterexample-contracts.md).
- **Complete feature group:** [Sparse rule contracts](parity/sparse-rule-contracts.md).
- **Complete feature group:** [Declared semantic values and ASTs](parity/semantic-value-types.md).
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
