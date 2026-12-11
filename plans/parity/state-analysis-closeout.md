# State-analysis delta closeout — complete at explicit native boundaries

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Reviewed 2026-12-11 against previous pin `b5eba1e35c19ad0911b486fe31acf16f4217b7da`.
Previous: [LALR read/follow propagation](lalr-read-follow-sets.md).
Next: [generated reduction action selection](generated-reduction-actions.md).

## Outcome and scope

The changed algorithmic surfaces in Bitmap, Digraph, States, State and its
Item/annotation classes are accounted for by the completed features below or
explicit native replacements. No additional unaccounted algorithmic delta was
found in this bounded review. This is not whole-class state parity, an audit of
all missing inventory rows, or a new runtime/performance signoff. Ledger statuses
are unchanged; only stale notes and their evidence links are corrected.

The source diff was inspected directly with:

```bash
git -C lrama diff b5eba1e35c19ad0911b486fe31acf16f4217b7da..6e5d75d9679195e0973e87b7d0736da0dfb6549c -- lib/lrama/bitmap.rb lib/lrama/digraph.rb lib/lrama/states.rb lib/lrama/state.rb lib/lrama/state
```

## Changed-contract/evidence reconciliation

| Source change | Current native behavior / boundary | Evidence |
| --- | --- | --- |
| Sparse Bitmap conversion and ordered short-circuit `any?` | Ordered Set snapshots preserve contents/truthiness; Set/Int32 replaces source integer bitmaps | [Bitmap predicate](bitmap-any.md), [retained Set contracts](bitmap-speed-priority.md) |
| Digraph recursive traversal replaced by frames | Explicit frames preserve union/SCC order and handle 100,000-node graphs; generic/Int32 limits remain | [Iterative Digraph](digraph-iterative.md) |
| Initial Item pooling, successor memoization, resolved LHS display | Native readonly rule-ID/position value Struct deliberately replaces object pooling; shared Rules/Symbols and displays characterized; composed hashing fixed | [Item contract](state-item-contract.md) |
| Transition index, stable replacement, metadata moves and closure invalidation | Source order/index/cache lifecycle ported; native sparse Goto metadata omits source nil entries and retains extra goto-follow values | [Transitions](ielr-state-transitions.md) |
| Rule-ID lookahead/source assignment, indexed rule-item matching and predecessor insertion | Duplicate productions retain reduction metadata; indexed Rule equality and State identity preserve ordered candidates/origins | [Conflicts](state-conflicts.md), [transitions](ielr-state-transitions.md), [origins](ielr-predecessor-origins.md) |
| State/total conflict counts, ID-ordered S/R resolution and selected R/R intersections | Source count/selection/expectation behavior ported; library raises ConflictError instead of SystemExit, CLI retains status/diagnostics | [Conflicts](state-conflicts.md) |
| Nonterminal enumeration and conditional split reconstruction | Cached ordered list resets before LR0/after splitting; actual splits clear reduction metadata, unsplit graphs retain it | [Origins](ielr-predecessor-origins.md), [transitions](ielr-state-transitions.md) |
| Single-pass includes/lookback construction and LA aggregation | Forward indexed walk/reverse suffix edges and ordered per-row unions ported; one needed reduction materialization after all contributors | [Transitions](ielr-state-transitions.md), [aggregation](lalr-lookahead-aggregation.md) |
| Memoized frozen bitmap-to-symbol arrays | Private snapshot keys/values cache symbol resolution; writable result copies replace frozen shared arrays | [Materialization](state-lookahead-materialization.md) |
| Follow-kernel boolean metadata and direct always-follow → goto-follow bitmap flow | Complete boolean membership and direct map forwarding agree; source identity-key maps become native Item value maps; state follow metadata remains Symbol arrays | [Kernel follows](ielr-kernel-follows.md), [follow bitmaps](ielr-follow-bitmaps.md) |
| Iterative all-predecessor item lookaheads, indexed goto/LHS consumers | Iterative dependency evaluation follows dot order; native Array(Symbol) and value-Item keys remain | [Conflicts](state-conflicts.md), [transitions](ielr-state-transitions.md) |
| Kernel-index contributions, containing-kernel dominance, filters and compatibility caches | Indexed matrices/filter work and shared stored/incoming evaluations ported; source mutable bindings/identity maps remain explicit boundaries | [Annotation paths](ielr-annotation-paths.md) |
| Distinct annotation insertion paths, subset propagation and queued changed matrices | Path matrices remain separate; pass-scoped indexes and copied mutable Set snapshots support retries/cycles | [Annotation paths](ielr-annotation-paths.md) |
| Lookahead merging and empty-annotation state initialization | Merge preserves callers, revisits processed successors and stops at first unprocessed transition; unannotated state initialization skips propagation | [Annotation paths](ielr-annotation-paths.md) |
| Memoized predecessor origins and shared construction cache | Positive-dot/suffix guards, ordered deduplication and per-construction lifetime ported; absent gotos compact out and typed value keys remain | [Origins](ielr-predecessor-origins.md) |
| Removed prefix-walk, matrix-merge and bitmap-reconstruction helpers | Their current consumers use the replacement algorithms above; unused native `first_kernels` remains an extra helper, not a current source requirement | [Transitions](ielr-state-transitions.md), [annotations](ielr-annotation-paths.md), [follow bitmaps](ielr-follow-bitmaps.md) |

Classic direct/read/follow methods were also audited even though their algorithm
was not the changed-delta trigger. Their full valid-graph values agree, while
native missing bases retain []/empty Set fallbacks versus source nil/TypeError;
see [read/follow propagation](lalr-read-follow-sets.md).

`compute_default_reduction` itself is unchanged by this source delta. Current
source/native code both gate on conflicts/error shifts, choose the largest raw
lookahead count and break ties by Rule ID. Existing source compute fixtures and
native regression evidence are retained; this review does not newly promote its
missing ledger row or claim full table/runtime parity.

## Explicit carry-forward work

| Surface | Finding / destination |
| --- | --- |
| `Context#compute_yydefact` → native `TableBuilder#compute_yydefact` | Source now uses selected tokens and reverse Rule-ID order; native still uses raw lookaheads and stored reduction order. Concrete next [runtime/codegen feature](generated-reduction-actions.md); not claimed fixed by state-analysis evidence. |
| Annotation `to_s` / contribution text and `Reporter::Ielr` | Source changed token-name/index formatting and added richer IELR output. Native annotation text override is absent and its existing split summary is not the new reporter. Rendering rows remain missing; retain this under CLI/reporting. |
| Source writable annotation bindings and Item object identity | Native getter/value APIs remain deliberate/scoped boundaries in partial rows, not equivalent mutable object APIs. |
| Native numeric domains, mutable collections and malformed graph handling | Remain partial or intentional divergences; exact known outcomes live in the corresponding completed feature pages. |
| C token enums/header paths and broader runtime/CLI output | Belong to native-target/Context/Output decisions after the action-table feature; plural native parameter generation already has [evidence](generator-params.md). |

## Ledger corrections and verification

Stale references to an older predecessor-origin traversal are removed from the
transition/goto/LHS aggregate notes. The LR0 row now identifies source Item pooling
as the documented native value replacement instead of an unexplained pending
implementation. The `setup_state` note records that replacement without promoting
its missing status or broader closure/constructor claims. All affected statuses,
regex IDs/vocabulary, baseline pin and counts remain unchanged.

Closeout changed only documentation/inventory notes. Fresh baseline `make lint`
(176 files), `make test` (1,051 examples) and regex `make inventory` pass; inventory
is rerun after the notes/main-plan edits. Runtime code, specs and reference
checkouts are unchanged, so previously committed paired/source/build/Logos/Alys
results are retained from the linked evidence rather than rerun without a new
code change. The locked full Ruby bundle still lacks gems; no full locked run is
claimed. Resolver re-audit remains deferred, and Set storage/dependency pins stay.
