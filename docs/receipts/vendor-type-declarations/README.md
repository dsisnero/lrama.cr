# U0 type declaration registry qualification

Implementation is isolated on `chore/vendor-main-update`, against frozen source
`15a5a018d11f59d04503b7591ce716d35f2bb565`. Canonical vendor/export remain
`6e5d75d9679195e0973e87b7d0736da0dfb6549c`; U0 migration and forward merges remain open.

## Behavior and evidence

Fresh root gates pass lint 283, default 1,930 and inventory 1,982/17 warnings.
The isolated committed baseline passes lint 252/default 2,312 and inventory
1,982/17 warnings with its separately pinned Porting binary. An initial attempt
using the root binary correctly rejected the candidate toolchain mismatch.
The isolated checkout already contained a two-test seed and nine implementation
lines on arrival. Those bytes were preserved; committed HEAD was temporarily
restored for fresh baseline and focused Red execution, then the seed restored.

`crystal spec spec/vendor_types_spec.cr` records 67 examples, 56 contract failures,
zero errors against HEAD. The original two exact assertions remain intact.
The expanded corpus is regenerated from the actual frozen source. It compares
complete observations, with no diagnostic filtering. Crystal builds run serially
using the root absolute `.crystal-cache` and `temp/vendor-update-logs/tmp`.

The native registry retains each first tagged nonterminal site, rejects another
tagged declaration with both locations, and ignores later untyped declarations.
Registry array replacement does not clear declaration history. The evaluator
collects `%type`/`%nterm` nodes and processes them after tokens, matching source
ordering when types precede tokens. Terminal tags route through the terminal
resolver, with source-ordered previous/current diagnostic sites. Resolver type
assignment also supports existing terminal records and located undefined names.

The 65-record paired corpus (26 real CLI workflows) covers tagged/untagged duplicates, repeated and mixed
`%type`/`%nterm`/token/precedence directives, same/different tags, distinct names,
aliases, multiline/CRLF sites, registry replacement/clear/add return identity,
LALR/IELR CLI status/stdout/exact stderr and unchanged output/report files.
Additional native Command checks establish owned-input closure on both
nonterminal and terminal type failures.

## Preserved mutation/runtime controls

Previously accepted duplicate parsed declarations now reject by contract. The
existing registry mutation tests instead parse distinct declaration names and
construct the same duplicate-ID records explicitly through the public array.
Their identity, replacement, reordering, clearing, nil-record, cache, parameterized,
inline, action, state and generated-runtime assertions are retained. Clearing an
array no longer permits a tagged `add_type` redeclaration; those array controls
append Type records directly, while the new API corpus tests the actual rejection.

Only eight of 39 old-pin registry observations change: two untyped-append
snapshots, two current parameterized source-site/tag snapshots and four resolver
results (undefined-name errors and accepted terminal assignment). Thirty-seven
complete observations match source directly. Two exact parameterized raw-tag
metadata boundaries retain the accepted native builder tag `<generated>` while
current source uses the effective `<first>` declaration; the integration check
proves that sole field difference explicitly, without changing the source oracle.
The previous parameter-site expectation adapter is removed. Source and native
generated programs still exercise reordered, repaired, parameterized and inline
tags. The C inline fixture now declares its result tag and assigns `$$ = 10;`,
while native keeps its existing expression syntax; their output assertions stay
unchanged. Source `prepare` return values are excluded from the result/error
collector: successful preparation is explicitly recorded with a nil error.

## Acceptance and limits

[Generated registry precheck](registry-precheck.txt) passes 37 shared observations,
two explicit raw-tag boundaries, two complete reference-location snapshots,
16 native parses and four C parses from the actual frozen source. Both frontends
also reproduce all 65 complete new observations.

All [35 acceptance/refreshed-fixture commands](gates.json) pass: lint 254,
default/actual Logos 2,381 each, actual source/frontend comparisons, diagnostics,
reports, params/lifecycle, runtime/typed values, inline/stdlib/unit policy,
isolated canonical inventory (1,982 rows/17 warnings) and build. The last four
checks refresh lint, default, actual Logos and type-registry execution after
fixture review restored distinct Id objects (and original identifier widths) for
the explicitly reconstructed duplicate records; output/value assertions are unchanged.
[Raw logs](gates/) retain complete results.

The [policy template](policy/template.json), [effective configuration](policy/config.json),
[real commands](policy/commands.json), [verification](policy/verify-type-registry.json),
[dry-run completion](policy/preview-type-registry.json), [completion](policy/complete-type-registry.json)
and [exported rows](policy/reviewed-export-rows.json) record the bounded located-token
`Grammar#add_type` contract in the existing isolated rehearsal. Its two collectors
each collect/execute/pass all 65 complete observations. The seven prior bounded
contracts are reverified after global input changes. No class-wide completion follows.

[Audit](policy/audit.json) passes all 4,052 rehearsal rows with 35 known provider
reports; these reports are not executed behavioral tests. The real export has
239 ported, 1,357 partial, 233 intentional divergences, 41 skipped and 2,182 missing.
[Stale review](policy/stale.json) retains five certified original claims and 329
pending, with eight bounded policies configured. Canonical migration remains gated.

The [earlier SimpleCov setup blocker](approval-blocker.txt) is historical: the user approved its
installation, and 311 unchanged source parser/grammar/resolver specs now pass.
Temporary `railroad_diagrams` 1.1.0 enables the full suite: 1,673 examples,
zero failures, one Bison 3.8+ compatibility case pending on host Bison 2.3. [Current source-suite evidence](../vendor-upstream-rspec/README.md) records
installation, isolated gem environment, commands and complete outputs. No source
specs were edited and no additional native claims follow from this source-only gate.

The completed checkpoint is bounded to the located-token registry contract and
its integrated native consumers. The active next packet is
[source/native assessment](../../handoff/vendor/ASSESSMENT.md), beginning with
historical `Context#compute_yydefact`; full U0, 329 pending stale claims and canonical
migration remain open. Reverify the eight bounded receipts as global inputs change.
Locationless IDs, unrestricted mutation/subclassing, arbitrary numeric/coordinate
ranges and wider new source APIs remain explicit native boundaries. Canonical
migration still requires full source/native assessment and pending stale claims.

## Ergonomics handoff mirror

Implementation, tests and real isolated rehearsal receipts are committed and
synchronized on `chore/vendor-main-update` at `ef36c00bdc48c8c2d86d81c8dee33ae8cfb49f29`.
This ergonomics branch mirrors documentation/evidence only; code and consumers
above run from `temp/vendor-main-update`. Its canonical vendor/export, main/core
and prior root stores, receipt stores and stash remain preserved.
[Root final gates](root-gates.json) record the configured ergonomics ledger.
Full U0 assessment/migration remains active; E2 is paused.
