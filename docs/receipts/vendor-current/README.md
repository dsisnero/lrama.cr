# U0 Type-location and explicit-trace qualification

Implementation is isolated on `chore/vendor-main-update`. Normative source is
`15a5a018d11f59d04503b7591ce716d35f2bb565`. The canonical vendor/export remain at
`6e5d75d9679195e0973e87b7d0736da0dfb6549c`; this component does not close U0.

The earlier receipts below are refreshed by the expanded [warning profile](../vendor-warnings/README.md), which records current rehearsal counts.

## Behavior and bounds

`Grammar::Type` accepts an optional `location:`, retains the supplied object,
and defaults to nil. Id/tag identity and equality semantics are unchanged;
equality ignores the location. `Grammar#add_type` captures the declaration token's
location before converting its identity. Both `%type` and `%nterm` retain exact
identifier sites through preparation. Existing native calls supplying a locationless
`Symbol::Id` retain nil; no location is invented from a tag or another declaration.

Explicit tracing selects rules by `original_rule`, not FIRST sets. Its RHS display
uses resolved derived-rule origins to exclude generated actions, preserving explicit
empty/nonproductive symbols and parameterized names containing `@` or `$`. Stream
append behavior retains one complete rule string followed by one newline. The
native legacy Rule-display and Symbol-name heuristics remain unchanged; this is a
prepared-grammar trace adapter, not a completed migration of those separate APIs.
Custom Rule-display overrides and arbitrary post-prepare graph mutation are not
certified by this contract. Native coordinate widths remain unchanged.

A separate target-source change rejects/ignores duplicate type declarations where
native registry controls currently retain/replace entries. Those maintained assertions
remain intact. This component qualifies construction and common declaration locations,
not complete current-source `Grammar#add_type`/type-registry parity.

## Red, Green and source evidence

[Baseline](baseline.json): root preflight/lint/default pass with the recorded inventory
store/export mismatch; isolated preflight/lint/default/inventory pass (1,982 rows,
17 known provider warnings). All Crystal builds are sequential with the root absolute
`.crystal-cache` and `TMPDIR=temp/vendor-update-logs/tmp`.

- `crystal spec spec/vendor_current_spec.cr`: [initial Red](red.txt), three examples,
  three contract failures, zero errors/pending. Constructor/parsed locations were
  absent; trace selection and RHS display lost explicit empty symbols.
- [Initial Green](green.txt): the same three source-backed assertions pass.
- [Stream Red](stream-red.txt): two additional examples found identical output text
  split into extra writes in the intermediate renderer. The final renderer restores
  the source/previous native write sequence, including repeated wrapper calls.
- [Expanded Green](expanded-green.txt): 121 normal examples: 25 constructor cases,
  33 parsed/prepared declaration cases, 61 trace cases and two stream cases. Complete
  location/error-caret records include Unicode, CRLF and multiple lines; nullable tags,
  id kinds, reference identity, default/explicit nil and location-independent equality
  are observed. Trace cases cover productive, nullable, nonproductive, unreachable,
  midrule, parameterized punctuation, disabled/default options and repeated wrappers.
- The maintained CLI test expecting omission of `empty -> ε` is intentionally migrated
  to an exact full trace from the frozen source. [Old expectation failure](old-cli-expectation.txt).
  This strengthens its output assertion for the changed source contract; the registry,
  legacy Rule-value and C/native runtime assertions are retained.

Live source observers execute the frozen checkout and verify its pin/clean tracked
files. Receipt mode operates on Porting's copied inputs without Git metadata; its
baseline, declared input trees, tools and policy bind that execution. Ruby fixture
reads and the receipt invocation specify UTF-8. Initial harness/compiler/schema,
dependency-input and locale corrections are not counted as behavioral Red.

## CLI alias and version-transition adapters

`make spec-vendor-current` compares all 121 observations in both actual frontends,
revalidates 36 report traces plus three Rule-value traces against the actual frozen
source, and exercises 24 real CLI workflows per frontend (12 grammars × LALR/IELR).
[Source observations](observations.jsonl), [CLI records](cli-source.jsonl).

The unmodified source CLI's `--trace=only-explicit-rules` still yields
`:only_explicit_rules`, which its Tracer ignores. All 24 source no-op observations
are retained. The working native alias is an existing deliberate boundary. Only
its trace-text expectation is adapted from the actual source Pipeline/Tracer API
using the supported `:only_explicit` key; source CLI status/stdout/output replacement
remain paired. Raw source CLI equivalence is not claimed. Generated files in this
trace corpus are inspected as CLI output, not executed as Crystal C-action programs;
separate maintained generated-runtime gates execute real compatible consumers.

Ordinary report and Rule gates preserve their previous source controls: 258 old-pin
report/annotation/trace observations plus 36 frozen-current explicit traces; 38 old-pin
Rule observations plus three current explicit traces. The current rows are independently
regenerated by the live source gate. All 50 old-pin report CLI workflows remain intact.
No expected trace is calculated from the native implementation.

## Real Porting evidence

[Reviewed policy](policy/template.json) defines only
`Type#initialize` and `Tracer::OnlyExplicitRules#trace` in the supported domains above.
[Effective configuration](policy/config.json), [command record](policy/commands.json).
The profile fingerprints source/target code trees, runtime shard sources, tools,
fixtures, observers and policy. Both source and native checks compare complete
observations before emitting collection protocol counts. Each check collects and
executes 121 records; default receipt execution and separate Logos gates are distinct.

Real revision-checked `update` attaches the actual new test reference, then `verify`,
`complete --dry-run` and `complete` record two current receipts in the **rehearsal**
store. No exported statuses are hand-edited. [Type verification](policy/verify-type.json),
[trace verification](policy/verify-trace.json), [completion receipts](policy/completions.json),
[stale worklist](policy/stale.json). Only these two rehearsal rows change; the 4,052-row
status totals remain unchanged. Two bounded contracts are certified, 332 stale rows
remain pending (75 historical ported); no namespace/type-container claim is renewed.

These receipts belong to their recorded project/input fingerprints. Re-run verification
when inputs or the combined profile change; do not carry archived receipts into a fresh
clone or future implementation. The ordinary 1,982-row canonical ledger is untouched.
The target-source structural audit still aggregates 35 provider-report failures,
versus 17 at the old pin. Neither count is executed Ruby/native behavior evidence.

## Integration and remaining U0 work

All 20 final commands pass: lint 245, default/actual Logos 1,985 each, canonical
isolated inventory 1,982 (17 known provider warnings), build and the integration
checks below. Evidence is recorded in [gates.json](gates.json) and
[gate-output.txt](gate-output.txt). Required checks include both normal frontends,
current-source/CLI/report/type/Rule controls, parameters and CLI lifecycle, real
runtime/typed values, exact inline/stdlib and unit-policy consumers, inventory and build.
The bounded corpus is not a proof of equivalence for all grammars or dynamic Ruby APIs.

Next: [warning-option and explicit-empty diagnostics](../../handoff/vendor/WARNINGS.md).
Finish the remaining 332 claims and full Git/context/native assessment, including
source-only APIs and provider boundaries, before applying the canonical migration and
qualifying main. Main → core → ergonomics and E2 remain queued.

The Rule projection gate restored its previously accepted `railroad_diagrams` 1.1.0
reference package under `temp/` and staged installed REXML 3.5.2; [environment](reference-environment.json).
No global install, lockfile update or vendor change was made. Setup/harness failures
were corrected before final acceptance and are not parser Red evidence.

## Ergonomics handoff refresh

Implementation, policies and real rehearsal receipts live on isolated main-based
`chore/vendor-main-update` checkpoint `46fbecee772c94310afd4a1a24667fa5e1471657`. Commands and source paths
above refer to `temp/vendor-main-update`. This branch mirrors documentation/evidence
only; product code and the canonical ledger are not merged here. [Root gates](root-gates.json)
retain the known shared-store/export mismatch; root preflight/lint/default pass.
Main/core/vendor pins, canonical export and the original stash remain unchanged.
