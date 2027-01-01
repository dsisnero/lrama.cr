# U0 current-source warning qualification

Implementation: isolated `chore/vendor-main-update`. Normative source is
`15a5a018d11f59d04503b7591ce716d35f2bb565`; the canonical vendor, export,
root shared store and original stash remain unchanged at this checkpoint.
This component does not close U0 or authorize the unapplied full migration.

The earlier warning receipts are refreshed by [located parameterized errors](../vendor-parameter-errors/README.md), which records current rehearsal counts.

## Contract and evidence

[Fresh baseline](baseline.json): root preflight/lint 283/default 1,930 pass;
root inventory has the recorded store/export mismatch. The isolated clone passes
preflight/lint 245/default 1,985/inventory 1,982 (17 known provider warnings).
All Crystal builds are sequential, with the root absolute `.crystal-cache` and
`TMPDIR=temp/vendor-update-logs/tmp`.


The packet's predicted ordinary `%empty` diagnostic Red was inaccurate. Both
ordinary controls already passed: the native builder retained an Empty node,
accidentally suppressing that warning. The corrected [source-backed Red](red.txt), `crystal spec spec/vendor_warnings_spec.cr`, records
21 examples, 14 contract failures, zero errors. Three provenance observations,
the missing conflict note, warning categories/aliases/order and invalid-category
text differ. Initial helper syntax/constructor corrections are setup work,
excluded from the behavioral Red. Source observers now raise unexpected errors;
only option-error observations intentionally capture exceptions.

The final normal corpus has 109 complete source/native observations. It covers
explicit/implicit and parameterized provenance, disabled/conflict-free controls,
64 three-category orderings, aliases, repeated flags, invalid categories, SR/RR
counterexamples, multiple lookaheads, aliases, token-redeclaration suppression,
and inline handlers, type tags and additional reductions. [Expanded Red](expanded-red.txt) exposed
an omitted second lookahead and ignored-inline type preparation failure, as well
as missing handler warnings. A further [109-example Red](edge-red.txt) has three option failures and one runtime error: empty
long arguments/interior empty categories differ, and `$0` indexes an empty semantic
RHS after Empty removal ([projection integration Red](projection-red.txt)). The repaired warning-specific CSV handling preserves
interior empty fields, discards trailing empty fields and distinguishes bare
`--warnings` from `--warnings=`. Nonpositive references skip RHS marking as in
current source; the [projection gate](projection-green.txt) keeps its existing `$0` assertions
and passes 104 observations, backend boundaries and generated C/Crystal executions.
[Final focused Green](edge-green.txt): 109 examples, zero failures/errors.
All source output is obtained by executing the
frozen checkout ([observations](observations.jsonl)), never by adding messages to native observations.

Builders now record `explicit_empty?` while the syntax nodes retain directive
locations. `%empty` is absent from semantic RHS arrays; parameterized alternatives
carry the flag into generated builders. Tests that formerly inspected an Empty
semantic RHS now assert both empty RHS/provenance and the original located syntax
node. They retain nullable production and line assertions.

Warning categories preserve source order: `none` clears categories and suppresses
token redeclarations; `all` clears `none`; `cex`/`counterexamples` enable examples;
their `no-` forms remove them. A global warning flag depends on an encountered
`all` and the final `none` state. In particular `none,cex` emits counterexamples
without conflict totals. Conflict totals without examples include the exact note.
CLI constructors pass the options hash, and inline-midrule warnings run at the
source workflow point before validation/output. Ignored handler/type warnings use
original declaration tokens; synthesized saved inline actions record call sites.

`make spec-vendor-warnings` revalidates all observations against the live frozen
source in both frontends and compares 98 real CLI workflows per frontend:
seven grammars × seven warning option sequences × LALR/IELR, including exact
status/stdout/stderr/output replacement ([source records](cli-source.jsonl)). Existing diagnostics integration retains
106 whole observations, 34 CLI observations and four executed generated programs;
its warning oracle intentionally moves to the actual current source. Two non-warning
parameterized-error CLI controls remain explicitly pinned (unknown rule/arity);
the raw 34 current-source CLI observations are retained and independently revalidated.
[Next packet](../../handoff/vendor/PARAMETER_ERRORS.md). Conflict-count
integration compares 42 complete current-source state/report/warning/validation
observations. This also corrects the old gate's stale state creation-order oracle:
18 rows already followed current-source state order before this warning change.
No state-computation behavior changes in this component.
Existing count, ordering, repetition and output assertions remain exact. Five native
CLI help boundaries update only their warning-option line to advertise the optional
category; their remaining stderr, status and file-lifecycle assertions stay exact.

## Bounds

The old counterexample report consumer retains its pinned behavior. The new warning
consumer visits every conflict lookahead, merges identical paths per conflict,
and renders current-source example text/derivations. It uses the existing native
bounded search backend and its 10-second path/120-second cumulative budgets;
current-source search optimizations and unrestricted algorithm parity are not
certified. A timeout or absent result is not proof of unreachability or global
minimality. This warning corpus does not certify replayable parser error witnesses.
Arbitrary post-compute mutation/cache invalidation, source `--no-inline`, newly
unsupported vendor APIs and wider native numeric domains remain outside scope.
U0 still requires the remaining changed APIs and full identity assessment.

## Acceptance

All [26 sequential acceptance commands](gates.json) pass: lint 247, default/actual
Logos 2,094 each, source/native warning and diagnostics, conflict/report, Type/Rule/
code projection, parameter/CLI lifecycle, runtime/typed values, vendor intake,
inline/stdlib/unit policy, inventory-preflight/inventory and build, plus token/mixed
warning gates. Inventory remains 1,982 rows with the same 17 provider warnings.
The broad inline gate passes 82 source C controls, 164 C action projections and
328 native configurations. Unit policy retains 352 metadata/export configurations,
164 identical native renders, and 40 source/160 native parser controls. These are
executed integration checks, separate from provider-report inventory warnings.

## Real Porting evidence

[Reviewed policies](policy/template.json), [effective configuration](policy/config.json),
[real command record](policy/commands.json), [exported row evidence](policy/reviewed-export-rows.json).
Revision-checked `update` attaches implementation/test references; `verify`,
`complete` dry runs and real `complete` operations qualify five contracts in the
isolated rehearsal. The direct accepted Porting CLI uses its explicit rehearsal
configuration; the ordinary repository wrapper continues to own the canonical
store. No exported statuses are edited by hand.

The existing [Type](policy/verify-type.json) and [trace](policy/verify-trace.json)
contracts are reverified against the changed global source/target/profile inputs.
[ImplicitEmpty#warn](policy/verify-empty.json),
[OptionParser#validate_warning](policy/verify-warning-options.json) and
[Logger#note](policy/verify-note.json) have current bounded source/native receipts.
Each warning check collects/executes/passes all 109 observations; the Type/trace
checks retain their separate 121-observation corpus. Complete/preview receipts
alongside each verification bind the same policy/profile and evidence SHA.
Warnings/Counterexamples/Grammar container claims are not automatically renewed.

The [stale worklist](policy/stale.json) records three certified historical claims
and 331 pending (74 historical ported); two additional new methods are qualified
outside that stale list. [Rehearsal audit](policy/audit.json) passes 4,052 rows with
35 known source test-provider report warnings; those reports are not executed
behavioral tests. The real export has 236 ported, 1,359 partial, 233 intentional
divergences, 41 skipped and 2,183 missing rows. Canonical inventory/export remain
unchanged at the old pin, as do the root shared store and original stash.

## Next and synchronization

[Located parameterized errors](../../handoff/vendor/PARAMETER_ERRORS.md) are next.
U0/full migration, remaining assessments and main→core→ergonomics merges remain
open; E2 stays paused. Implementation, tests, policies and this evidence are committed
on the isolated main-based update branch; the ergonomics branch mirrors the handoff.
Commit/rebase/push and clean synchronization are checked before session completion.

## Ergonomics handoff refresh

Implementation and real rehearsal receipts live on isolated main-based
`chore/vendor-main-update` checkpoint `94011682548349b752490da9dbb0ef2ba12fa206`. Commands and source paths
above refer to `temp/vendor-main-update`. This branch mirrors documentation/evidence
only. [Root gates](root-gates.json) retain the known shared-store/export mismatch;
root preflight/lint/default pass. Main/core/vendor pins, canonical export, root store
and original stash remain preserved.

The [post-commit stale check](policy/stale-postcommit.json) retains three certified
historical claims and 331 pending after implementation commit and push.
