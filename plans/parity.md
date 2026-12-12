# Parity plan — lrama.cr

## Where we are

- **Current focus:** implicit-empty warnings preserve original builder selection,
  LHS locations, source highlights and exact logger output in both frontends.
  See [completed empty diagnostics](parity/implicit-empty-warnings.md).
- **Next up:**
  1. Port [name-conflict warnings](parity/name-conflict-warnings.md):
     preserve parameterized definition order, symbol names/aliases and exact output.
  2. Continue runtime/codegen, then CLI warnings/IELR annotation reporting.
     Correctness and runtime remain the priorities; Set storage is retained and
     resolver re-audit stays deferred. Use existing evidence for completed work.
  3. Repair native Ruby discovery/reconciliation before a separate parser migration.
- **Status by area:**
  - Tooling: regex inventory rebased; Alys fork and regex-automata allocation fix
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
  - Runtime/codegen: plural native parameter APIs execute in both lexer backends.
    Selected action cells and raw tables now have paired/execution evidence; C enums stay scoped.
  - CLI/reporters: token, mixed-reference and implicit-empty warnings are ported;
    name-conflict/remaining warnings and richer IELR/annotation reporting remain open.
- **Pins and scope:**
  - Current: `ruby/lrama v0.8.0-193-g6e5d75d9`, commit
    `6e5d75d9679195e0973e87b7d0736da0dfb6549c` under `lrama/`.
  - Previous: b5eba1e; [archived ledger/probes](parity/baselines/b5eba1e/README.md).
    Old source/test snapshots are recoverable from host commit `4efdafa`.
  - Delta: 205 commits, 214 changed files. All 43 previously reviewed rows are
    accounted for; five ported claims were downgraded. See
    [per-row decisions and delta reports](parity/upstream-upgrade.md#transition-evidence).
  - Current ledger: 159 `ported`, 176 `partial`, 13 `intentional_divergence`,
    and 946 `missing` declarations; 1,294 declarations and 453 test rows total.
    Missing means unaudited, not proven absent. These are not completion percentages.
  - Discovery remains regex over all Ruby under the reference checkout, including
    documentation/examples. No parser, scope, or kind-vocabulary migration occurred.
- **Last checkpoints:** implicit-empty diagnostics complete; `3b718f7` mixed warnings;
  `e722d27` token warnings; `4423f8e` generated actions; `210db88` state delta.
  [The upgrade plan](parity/upstream-upgrade.md#ordered-subsequent-areas) owns the
  completed state-analysis scope and subsequent order. The resolver re-audit guide
  is deferred at user request; existing evidence is retained without new claims.
- **Gates (2026-12-12):** `make lint` (186 files), `make test` (1,177 examples),
  `make inventory` (1,294 declarations / 453 tests; regex), `make build`,
  `make spec-logos`, and `make spec-alys` pass. These native results prove
  regression integrity, not complete parity with the new reference.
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
- **Separate tooling limitations (rechecked 2026-12-03):** online resolution still
  selects Chiasmus v0.3.4. Strict Tree-sitter discovery works and the installed
  skill now retains Ruby `interface` rows, but emits no RSpec `test` rows;
  Ruby facts still contain zero definitions across 182 files. Retain regex.
  See the [completed discovery check](parity/chiasmus-discovery.md) for counts,
  reproduction commands and migration blockers.

## Current work and evidence

- **Complete transition:** [audit, rebase, and checks](parity/upstream-upgrade.md).
- **Complete feature:** [current Precedence contract](parity/precedence-current.md).
- **Complete feature:** [Symbol::Id/Type](parity/symbol-id-type.md).
- **Complete feature:** [Counter bounds and integer domain](parity/counter-bounds.md).
- **Complete feature:** [RHS nodes/actions](parity/grammar-nodes-actions.md).
- **Complete feature:** [Rule identity/location lowering](parity/rule-lowering.md).
- **Complete feature:** [Declaration nodes/evaluation](parity/declaration-evaluation.md).
- **Complete feature:** [Terminal resolution](parity/terminal-resolution.md).
- **Complete feature:** [Character/code allocation](parity/character-codes.md).
- **Complete feature:** [Precedence normalization](parity/precedence-normalization.md).
- **Complete feature:** [Plural generated params](parity/generator-params.md).
- **Complete feature:** [Quoted aliases/tags](parity/lexer-strings-tags.md).
- **Complete feature:** [Action refs/quoting](parity/action-reference-quoting.md).
- **Complete feature:** [Action-body lexing](parity/action-body-lexing.md).
- **Complete feature:** [Lexer trivia/lookahead](parity/lexer-trivia.md).
- **Complete feature:** [Directive boundaries](parity/lexer-directive-boundaries.md).
- **Complete feature:** [Rule value/display contracts](parity/rule-values.md).
- **Complete feature:** [Destructor binding precedence](parity/destructor-binding.md).
- **Complete feature:** [Bitmap predicate iteration](parity/bitmap-any.md).
- **Complete feature:** [Iterative Digraph traversal](parity/digraph-iterative.md).
- **Archived experiment:** [Packed bitmap storage](parity/packed-bitmaps.md).
- **Complete change:** [Restore bitmap runtime baseline](parity/bitmap-speed-priority.md).
- **Complete feature:** [LALR/IELR conflict handling](parity/state-conflicts.md).
- **Complete feature:** [IELR transitions and caches](parity/ielr-state-transitions.md).
- **Complete feature:** [Contribution paths and compatibility](parity/ielr-annotation-paths.md).
- **Complete feature:** [Predecessor origins/dependencies](parity/ielr-predecessor-origins.md).
- **Complete feature:** [Lookahead materialization](parity/state-lookahead-materialization.md).
- **Complete feature:** [IELR follow bitmap flow](parity/ielr-follow-bitmaps.md).
- **Complete feature:** [LALR lookahead aggregation](parity/lalr-lookahead-aggregation.md).
- **Complete feature:** [State Item value/progression](parity/state-item-contract.md).
- **Complete feature:** [IELR kernel-follow membership](parity/ielr-kernel-follows.md).
- **Complete feature:** [LALR read/follow propagation](parity/lalr-read-follow-sets.md).
- **Complete review:** [State-analysis delta closeout](parity/state-analysis-closeout.md).
- **Complete feature:** [Generated reduction actions](parity/generated-reduction-actions.md).
- **Complete feature:** [Token redeclaration warnings](parity/token-redeclaration-warnings.md).
- **Complete feature:** [Mixed-reference warnings](parity/mixed-reference-warnings.md).
- **Complete feature:** [Implicit-empty diagnostics](parity/implicit-empty-warnings.md).
- **Active next area:** [Parameterized name-conflict warnings](parity/name-conflict-warnings.md).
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
