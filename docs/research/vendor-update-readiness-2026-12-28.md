# ydah posts and vendor-update readiness

Read-only assessment on 2026-12-28, extending the
[grammar design review](grammar-design-review-2026-12-28.md). No submodule pin,
ledger decision, implementation, or main/core branch changes here.

## Recommendation

Keep vendor tracking. The new upstream work contains useful correctness and
authoring improvements; permanently freezing the port would lose those benefits.
Keep native ergonomics separate, and qualify an upstream update as its own phase.
The branch separation makes this feasible, but this research does **not** prove
that the newer vendor already works with our code or can merge without repairs.

First triage the IELR correctness regressions from upstream #966 on our accepted
core. Reproduce before claiming that our implementation is affected or fixed.
For an eventual baseline migration, evaluate the release candidate and the
post-release fixes separately. Do not choose a moving ref merely because it is
newest, or assume a release tag guarantees compatibility.

## Blog recheck

The public homepage, archive, site searches and the linked posts were checked.
The latest Lrama-focused post located remains the April 2026 talk announcement;
the homepage also exposed an August 2026 Astel post relevant to source tooling.
The archive/homepage snapshots differ in their newest entry, so discovery cannot
prove there are no later unindexed, private, deleted or uncrawled posts. These are
short design observations, not full translations. Existing summaries remain in
[the reading index](ydah-lrama/README.md).

| Post | Design relevance |
| --- | --- |
| [Diary #1, displayed 2023-12-23](https://ydah.hatenablog.com/entry/2024/05/25/212118) | Parameterized productions and reusable grammar patterns support keeping combinators and named semantic interfaces. The canonical URL reflects a repost. |
| [Diary #2, 2023-12-24](https://ydah.hatenablog.com/entry/2023/12/24/003000) | Clear CLI behavior and precise grammar/action errors are central usability work; they deserve priority alongside shorter grammar notation. |
| [Diary #3, 2024-06-02](https://ydah.hatenablog.com/entry/2024/06/02/024049) | The language-extension goal is maintainability of real grammars, not just compact examples. Evaluate changes on MiniLang/iCalendar and representative larger grammars. |
| [Racc syntax, 2024-12-21](https://ydah.hatenablog.com/entry/2024/12/21/100000) | Grouping and repetition can reduce duplication. Borrow syntax with explicit semantic-value/action-order contracts; similar spelling is not a compatibility proof. |
| [RubyKaigi announcement, 2026-04-18](https://ydah.hatenablog.com/entry/2026/04/18/154030) | Separate parser-context, state-merge, lexical and semantic ambiguity. Keep PSLR explicit; it does not remove every need for semantic or lexer context. |
| [Astel, 2026-08-31](https://ydah.hatenablog.com/entry/2026/08/31/200000) | Source-preserving edits, retained trivia/locations and explicit edit conflicts are useful tooling patterns. Prism parses Ruby, so adopting this approach does not mean using Prism to parse Crystal actions. |

The 2026 PSLR discussion strengthens the original architecture, but argues
against one broad “smart lexer” switch. Explain which layer resolves each
ambiguity, and expose the selected scanner/profile behavior in inspection tools.
The Astel post reinforces a provenance/edit-plan approach to action rewrites and
future grammar codemods; a source map and semantic checks still matter after
syntactic validation.

## Exact upstream observations

The GitHub connector returned the following frozen observations. The
[machine-readable receipt](../receipts/grammar-design-review/upstream-check.json)
records their scope and limits.

| Reference | Observed commit | Difference from our ordinary pin |
| --- | --- | --- |
| Current pinned Ruby Lrama | `6e5d75d9679195e0973e87b7d0736da0dfb6549c` | Existing `v0.8.0-193-g6e5d75d9` baseline |
| Verified `v0.8.1` tag, commit dated 2026-12-23 | [`53864e09c340527205a3e676323ba80d23377939`](https://github.com/ruby/lrama/commit/53864e09c340527205a3e676323ba80d23377939) | 213 commits ahead, zero behind |
| Retrieved `master`, commit dated 2026-12-28 | [`15a5a018d11f59d04503b7591ce716d35f2bb565`](https://github.com/ruby/lrama/commit/15a5a018d11f59d04503b7591ce716d35f2bb565) | 254 commits ahead; 41 beyond the tag |
| Retrieved `ydah/lrama:pslr_parser` | [`5155ce7aecf3b7e16d91e79e7e4f81cb8382439c`](https://github.com/ydah/lrama/commit/5155ce7aecf3b7e16d91e79e7e4f81cb8382439c) | Still the separate pinned PSLR comparator |

The two large compare responses each contain exactly 300 file records. Treat
those lists as potentially capped, even though the connector's `too_large` field
was unspecified; they are not a full changed-file inventory. The tag-to-master
comparison returns 55 file records. An upgrade must obtain the complete git delta
and run full discovery. No new row count or complete compatibility assessment can
be inferred from these API lists. “Verified tag” means the tag resolved to that
commit; the releases/latest page could not be fetched, so this is not a claim
that every published release was enumerated.

## Changes to evaluate

| Upstream evidence | Local impact and required decision |
| --- | --- |
| [#966: IELR compact splitter and two correctness fixes](https://github.com/ruby/lrama/pull/966) | Highest-priority correctness triage. Exercise transition redirection/lookahead propagation and unreachable split states before attempting the optimization. Native PSLR adds its own compatibility requirements; replacing the splitter wholesale is unsafe without those checks. |
| [#954: rule/state-indexed reduction goto tables](https://github.com/ruby/lrama/pull/954) | Our runtime still reads `yypgoto`/`yydefgoto`. Choose an explicit compatibility adapter or coordinated table-builder/runtime change. Include LAC, witness probes, recovery and generated hooks among consumers. Upstream C timings do not establish a Crystal improvement. |
| [#771: typed inline actions](https://github.com/ruby/lrama/pull/771) | Audit once-per-occurrence action evaluation, unused/repeated reads, nested/empty alternatives, locations, precedence and midrules. Preserve both results and side effects. Decide how native callable/operator values map to Crystal; do not retain textual splicing merely for old output similarity. |
| [#993: suffixes on parameterized calls](https://github.com/ruby/lrama/pull/993) | The observed head includes a compositional grammar improvement after the release tag. Test the whole-call suffix, nested arguments, captures/type tags and empty/nonempty value shapes separately in `.y` and `.crg`. Do not infer current support from similar existing EBNF. |
| [Frozen NEWS: unit-rule elimination and additional APIs](https://github.com/ruby/lrama/blob/15a5a018d11f59d04503b7591ce716d35f2bb565/NEWS.md) | Decide explicitly about optional optimizations that skip reduction hooks, raw token numbering, C prefixes/structured tags and Ruby-specific startup caching. They have different native relevance; accepting and silently ignoring a semantic switch is insufficient. |
| [Frozen syntax-diagnostic guide](https://github.com/ruby/lrama/blob/15a5a018d11f59d04503b7591ce716d35f2bb565/doc/syntax_diagnostic.md) | Consider stack-pattern diagnostics and coverage tooling after source/provenance contracts. Preserve C3 replay, LAC/on-error-reduce behavior and honest incomplete results; do not transfer a completeness claim without its analysis. |
| [Frozen manual](https://github.com/ruby/lrama/blob/15a5a018d11f59d04503b7591ce716d35f2bb565/doc/manual/manual.md) | Interpreter, preprocessing, graph snapshots/diffs and validated sentence generation fit our authoring-tool direction. Keep token-level/table interpretation separate from actual lexical, action and generated-runtime equivalence. |

These are upgrade surfaces identified from upstream metadata/descriptions and
local interfaces, not completed independent reviews of the upstream patches.
No claim is made that our port exhibits #966's failures. The experimental PSLR
comparator being unchanged does not make the ordinary vendor delta risk-free,
nor does it change our paper-defined LAC acceptance requirements.

## Keep the update path open

1. **Freeze inputs.** Use an isolated real clone based on main and an exact target
   commit. Preserve root `plans/project` and its stash. Record the complete vendor
   delta, Ruby/Crystal versions, dependencies and reproducible old/new oracles.
   Do not replace the separate PSLR comparator implicitly.
2. **Separate compatibility from adoption.** Classify changes into source behavior
   to port, native equivalent, explicit unsupported feature, C/Ruby-only boundary,
   and optional optimization. Produce a feature/API delta map. Add a capability
   declaration rather than pretending that new directives and backends all work.
3. **Migrate through real Porting.** Discover all new/deleted/renamed occurrences;
   preview revision-checked identity/decision changes, review exact rows and
   references, then export through Porting. New APIs start unaudited. Imported
   evidence must be reverified where its source/implementation/tests changed.
   Do not hand-edit statuses, preserve stale evidence as current, or force the
   new baseline to retain 1,982 rows or the same warning count.
4. **Qualify main at its scope.** Port upstream regressions before behavior changes;
   compare default/Logos frontends, grammar lowering, reports, parameterized/inline
   actions, CLI lifecycle and generated native/source controls. Preserve assertions.
   When source-derived results intentionally change, explain the new result with
   evidence rather than blindly refreshing snapshots.
5. **Integrate forward into core.** Reconcile shared grammar/state/table interfaces
   while retaining the native `.crg`/PSLR contract. Run C1-C6 generated checks,
   independent PSLR requirements, witness replays, typed values, hooks, recovery,
   backend capability controls, examples and compatibility-before-performance checks.
   Keep the one shared LR pipeline; do not fork an entire second engine for DSL sugar.
6. **Integrate core into ergonomics.** Keep E1 and subsequent API consumers passing.
   Native ergonomics should depend on reviewed shared IR/runtime interfaces rather
   than vendor state-number or C-layout assumptions. New syntax remains opt-in and
   documented; maintain old grammar behavior unless a separately reviewed change
   is intended.
7. **Accept each branch separately.** Require clean committed-clone install/build,
   normal/runtime gates and a fresh real SQLite audit, updated pin/plan/evidence,
   scoped review, commit and synchronization. Then merge accepted fixes forward.
   A tag bump alone, metadata-only comparison or conflict-free merge does not close
   the upgrade phase.

A reasonable next vendor task is a **triage packet**, not an immediate pin bump:
run #966's regression families on the current core, map the 213-commit release
candidate delta completely, and review the 41 post-tag commits before selecting
the target. That track can inform priorities without mixing a baseline migration
into the queued E2 ergonomics capability. If its regressions expose a shared bug,
correctness takes priority on core under the existing branch policy.
