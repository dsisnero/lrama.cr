# U0 Context default actions and IELR dominance qualification

Status: bounded checkpoint complete; full U0 assessment and canonical migration remain gated.
Implementation is isolated in `temp/vendor-main-update` on `chore/vendor-main-update`. Root ergonomics mirrors
this documentation only; canonical vendor/export stay at `6e5d75d`.
Frozen source: `15a5a018d11f59d04503b7591ce716d35f2bb565`.
Isolated implementation commit: `6a17b92cfb14f4389fb2ba973d7b6bf39b70c53d` (pushed and synchronized).

## Source and supported contract

The historical `Context#compute_yydefact` claim is reviewed against frozen
`lib/lrama/context.rb` (method starts at 307), `spec/lrama/context_spec.rb`
(selected reductions, source rule order, duplicate productions, precedence and
complete tables), and `lib/lrama/state/inadequacy_annotation.rb#resolve_conflict`.
Native consumers are `src/lrama/table_builder.cr`, its packed tables and
`to_tables`, plus `src/lrama/state/inadequacy_annotation.cr`.

The existing table/unit corpus plus two inferred characterization witnesses
(`shared-pure` and `nonassoc-error-shift`) give thirteen actual grammars. They
exercise LALR/IELR, both keep-unreachable policies,
normal/reversed reduction order, unit elimination and reduction preservation:
416 complete records. Each compares all twelve raw fields, six unit metadata
fields, default-rule IDs, complete decoded terminal/goto matrices, and the
reduction-preserving runtime export against actual source constructors. Default
encoding is independently asserted as rule ID plus one, or zero without a default.
Coverage asserts selected/disabled shifts, nonassociative errors with/without a
default, and source shared closure rows (including three distinct states sharing
one row). Source-private row identity is observed to establish coverage; native
row storage deduplicates by value. This is no identity/performance equivalence claim. Source `split_stable?` filtering
and optimized splitter APIs are separate pending assessments; this checkpoint
does not certify complete new annotation-list identity or presentation.

A separate actual source grammar supplies seven reductions and seven possible
shift tokens (plus no shift). All subsets of up to three reductions in forward/
reverse order give 1,024 complete winner observations, including empty/singleton,
R/R source order, default shift, lower/higher/equal precedence, left/right,
precedence-only and nonassociative errors. Caller arrays must remain unchanged.
This covers supported internal action lists, not arbitrary invalid graphs,
multiple shifts per token, Ruby mutation/subclasses or unbounded numeric domains.

## Red and implementation

The initial focused test produced eight intended failures out of 416: only IELR
plus keep-unreachable on the nonassoc/error-shift grammar differed. Native retained
two spurious YYerror isocores (ten states versus source eight). The complete
observations were retained; no unreachable rows were filtered to force agreement.

The native dominance resolver now follows frozen source table order: no shift
chooses the earliest reduction; a shift without precedence wins immediately;
reductions are considered in rule order; an earlier unresolved reduction wins
if a later rule discards the shift; a nonassociative error clears all alternatives.
The input action array is preserved. Focused Green passes 417 specs: 416 complete
tables plus the exact 1,024-winner corpus. The full suite passes 2,798 examples.

## Generated consumers and explicit native recovery boundary

Two new grammars execute eight source C parsers and 32 native generated
configurations (LALR/IELR, unit flags, both frontends and generated lexers),
including parser reuse after failure. Every source/native output has an exact
assertion. Forty statuses agree per frontend/backend; four recovery statuses
differ explicitly: with recovery enabled, `n+` is repaired and accepted natively,
while source C panic recovery rejects EOF. This retains the documented
[Runtime insertion/synchronization boundary](../../../plans/parity/generated-runtime-execution.md)
and does not change runtime behavior or claim universal C recovery equivalence.
The native adapter now accepts an explicit per-case recovery flag; existing cases
retain the default disabled setting. The initial harness omitted that flag; enabling
it exposed the documented insertion difference. The original raw comparison failure
is retained as [boundary evidence](recovery-boundary-red.txt).

## Acceptance, receipts and migration gates

All [36 acceptance commands](gates.json) pass; [full logs](gates/) retain lint
(256 files), default/actual Logos (2,798 each), current source/native comparisons,
80 complete table layouts and 80 C/320 native configurations, 352 unit table/export
configurations, 164 identical unit-preserving renders, 40 C/160 native unit consumers,
CLI/report/params, typed values, registry, inline/stdlib, build and inventory gates.
Canonical inventory remains 1,982 rows with 17 known warnings.
[Five final post-document checks](final-gates.json) also pass: isolated inventory
and root preflight/lint (283 files)/default specs (1,930)/configured inventory.

[Real Porting commands](policy/commands.json), [template](policy/template.json),
[effective isolated configuration](policy/config.json), [Context verification](policy/verify-8.json),
[dry-run](policy/preview-8.json), [completion](policy/complete-8.json) and
[actual exported row excerpts](policy/reviewed-export-rows.json) qualify the bounded
Context contract in the existing rehearsal. The dependency `InadequacyAnnotation#resolve_conflict`
retains its partial status with updated real references/notes; broader malformed/mutable
action APIs are not certified. Source and native receipt collectors
each collect/execute/pass 1,440 observations (416 complete tables plus 1,024 winners).
All eight prior bounded contracts are reverified and completed after shared input
changes; their verify/preview/complete receipts are retained alongside the new one.
[Audit](policy/audit.json) passes 4,052 rows with 35 known source test-provider reports;
these structural reports are not behavioral passes. Rehearsal statuses remain
239 ported, 1,357 partial, 233 intentional divergences, 41 skipped and 2,182 missing.
[Stale review](policy/stale.json) now has nine bounded policies, six certified original
claims and 328 pending. Canonical inventory/export/vendor remain separate and unchanged.
No whole Context, table API, annotation class or generator completion follows.
Unchanged source RSpec evidence remains 1,673 / zero failures / one Bison 3.8+
pending on host Bison 2.3; this checkpoint does not certify that skipped case.
[Active assessment and remaining migration gates](../../handoff/vendor/ASSESSMENT.md).
