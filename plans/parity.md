# Parity plan — lrama.cr

## Where we are

- **Current focus — `feat/crystal-idiomatic-generator`:** correctness before
  convenience work. C1-C6 are complete; Command stack clean acceptance is published.
  [Completed area and packets](parity/generator-correctness.md); pins/counts unchanged.
- **Latest gates — C6 complete:** lint 280 files; default/Logos
  1,895 specs each; all 61 native core requirements pass on actual default/Logos
  frontends (30 additional Logos seeds). Matrix: 144 current passes, eight main
  controls, 12 unprofiled controls, 24 explicit rejections; matched-scope timing.
  C1-C5 generated controls, typed values, params/CLI, Ruby/C runtime and profiler
  checks pass. Root inventory retains its nine known references; preserve store/stash.
  Fresh install/build/samples/examples and isolated inventory pass (1,982 rows; 17 warnings).
  [C6 receipts](../docs/receipts/product-qualification/README.md), [safe inventory](../docs/handoff/generator/GATES.md).
- **Next up — explicit main publication approval:**
  1. Acceptance candidate `bd221e1` on `chore/command-stack-acceptance` contains
     all three fixes plus clean receipts/changelog. [Evidence and approval blocker](https://github.com/dsisnero/lrama.cr/blob/bd221e1b9605794f90af27a27da59402c11f3286/plans/receipts/command-stack-integration/README.md).
     Automatic approval review rejected the default push; remote main stays `c4155c4`.
  2. Obtain approval to fast-forward main to that candidate and record publication;
     recheck main's head first. No indirect default-branch update or force push.
  After publication, prepare isolated feature sync with C1-C6/Command gates; preserve root store/stash.
  Clean gates: lint 223; default/Logos 1,644; naming/IO/CLI/params/typed runtime;
  fresh inventory 1,982 (17 warnings), three fresh profiles/462 observations pass.
  Naming closed; opaque code caller-owned; convenience/residual/resolver work deferred.
- **Goal:** [complete the port](parity/port-completion.md), with gates and commit/sync after each phase.
- **Acceptance scope:** prior [full acceptance](parity/full-acceptance-closeout.md)
  records historical scoped gates and classification of all 1,982 occurrences at
  revision 2079. Independent review found two CLI regressions in that closeout; missing 0
  and passing upstream tests do not certify all native behavior. The 1,449 partial
  rows and imported historical claims still limit whole-port completion claims.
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
    hooks and recovery. LAC preserves canonical expected tokens while honoring
    intentional `on_error_reduce` provenance before error reporting. Declared
    AST/object/struct values now use a typed semantic channel; existing primitive
    runtime interfaces remain supported. Source C template/public APIs remain
    explicit native boundaries.
  - CLI/reporters: integrated warning/diagnostic phase complete at native boundaries;
    complete report/trace/CLI and IELR/annotation text has scoped Phase 3 evidence.
    CLI define/input lifecycle now has full option/lifecycle, boundary, actual CLI and
    generated LALR/IELR execution evidence with `Grammar#ielr_defined?` completed;
    source-shaped Command workflow, Logger/Reporter/Tracer keyword APIs and public
    tracer subclasses are complete with ten verified method completions; profile gems,
    C/header output and error-class/TTY bounds stay explicit.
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
  - Canonical ledger: 244 `ported`, 1,449 `partial`, 248 `intentional_divergence`,
    41 `skipped`, 0 `missing` rows; 1,982 occurrences including 604 lexical test rows.
    Missing means unaudited, not proven absent. These are not completion percentages.
    Original regex ledgers (1,294 declarations / 453 tests) and provenance remain
    frozen history; reviewed occurrence identities are now live.
- **Latest phase:** [C6 supported product](../docs/receipts/product-qualification/README.md), complete.
- **Next phase:** approved main publication, then isolated feature sync; naming closed, resolver work deferred.
- **Last checkpoints:** `4e43127` sparse rules; `be42ee6` semantic values; `a73e20a` projections.
  [Earlier checkpoint history](parity/feature-phases.md#checkpoint-history).
  [The upgrade plan](parity/upstream-upgrade.md#ordered-subsequent-areas) owns the
  completed state-analysis scope; the feature-phase plan owns remaining order. The resolver re-audit guide
  is deferred at user request; existing evidence is retained without new claims.
- **Latest repair gates (2026-12-22 UTC):** lint (223 files), default/Logos tests
  (1,620 examples each), generated lexer contracts, CLI lifecycle (55 shared /
  15 boundary records, 17 CLI workflows, 16 generated parsers), CLI report (70 shared /
  five boundaries), preflight/inventory and typed reconciliation pass at their
  documented boundaries. Fresh primary OptionParser verification/check passes all
  165 observations; two partial rows gain evidence at revision 2081, counts unchanged.
  [Receipts](receipts/cli-argument-regressions/README.md). Known 17 provider warnings persist.
- **Prior full acceptance gates (2026-12-22 UTC):** `make lint` (223 files), `make test`
  (1,611 examples), `make spec-logos`, `make spec-alys`, `make build-examples`,
  `make samples-all`, all integration scripts, full upstream RSpec (803 examples,
  isolated git config), `make porting-worklist`, `make inventory` (1,982 rows) and
  clean-checkout install/build/sample checks pass. Closeout review maps all rows at
  revision 2079 with missing 0 in [residual API boundaries](parity/residual-api-boundaries.md);
  fixed stale tracked SQL example output, nullable-location audit probes and EOF-repair
  declaration fixture from source C evidence. [Full receipts](receipts/full-acceptance/README.md),
  [CLI lifecycle receipts](receipts/cli-lifecycle/README.md) and
  [CLI report receipts](receipts/cli-report/README.md) retain complete evidence; the
  17 source discovery provider warnings remain the known baseline.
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
  from the completed declaration guide. Native CLI error classes/help/version/
  debug/header/custom-skeleton/profile and `--cst` surfaces are explicit boundaries;
  native profile gems are replaced by Profiler summaries (intentional divergence);
  source C/header/TTY/error-class boundaries and the tracer CLI alias stay explicit.
  Closeout records all remaining C/Context/Output/Racc/ERB and documentation/test
  boundaries in residual-api-boundaries.md; no missing ledger rows remain.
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

- **Complete feature group:** [Full acceptance and ledger closeout](parity/full-acceptance-closeout.md);
  [residual boundaries](parity/residual-api-boundaries.md).
- **Complete feature group:** [CLI command, logger, reporter and tracer contracts](parity/cli-report-api-contracts.md).
- **Complete feature group:** [CLI define values and input lifecycle](parity/cli-lifecycle-contracts.md).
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
