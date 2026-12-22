# Remaining feature phases

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Reorganized 2026-12-12 at user request: larger, coherent work groups replace
component-sized milestones. Existing completed evidence and ledger statuses stand.

## How to execute a phase

A phase is a reviewable product capability spanning implementation, source-derived
tests, integration, inventory decisions and documentation. Its component fixes
are tasks within that phase. Continue across those tasks until the shared exit
criteria pass; a single message fix, helper audit or additional probe does not
complete the phase. Do not manufacture work where existing evidence suffices.

Use red source-derived cases, repair behavior, then verify combined consumers.
Keep intermediate work buildable and record unfinished tasks on handoff. Commit
completed phase work with its tests, inventory and plan before moving to the next
phase. Intermediate progress commits do not close a phase. Change scope only for
a concrete dependency or a separately useful capability, and record the reason.

Every phase requires lint, test, inventory, build, Logos and Alys gates; accurate
symbol evidence; documented native boundaries; scoped diff review; commit and
remote sync. Additional acceptance criteria below define the capability delivered.
No change to source/dependency pins, regex IDs, Set storage or value Items is
implied. The resolver re-audit remains deferred at the user's request.

## Phase 1 — Grammar diagnostics and CLI warning behavior (complete)

Completed 2026-12-12: [implementation, integrated acceptance and boundaries](grammar-diagnostics.md).

**Outcome:** supported grammars produce a consistent, source-compatible diagnostic
stream through both library and CLI, with correct flags, order and generation
behavior across warning components.

Work as one group:

- Complete NameConflicts, RedefinedRules, Required and UselessPrecedence behavior
  against the current pin, including collisions/aliases, repeated definitions,
  %require and used/unused precedence. Start with the
  [completed name-conflict notes](name-conflict-warnings.md); see phase completion evidence.
- Integrate existing TokenRedeclarations, MixedReferences, ImplicitEmpty and
  Conflicts evidence. Cover interactions and duplicate emission, logger ownership,
  exact prefix/newline/location formatting, flag defaults and dispatcher order.
- Verify diagnostic-related CLI options, validation failures, exit status,
  stdout/stderr routing and whether generation proceeds or is blocked. Inspect
  current option/context behavior before extending it; preserve native APIs.
- Build a shared corpus with clean, individual-warning and combined-warning
  grammars. Reuse existing probes; add complete combined output comparisons and
  successful native generated executions in both lexer frontends.
- Reconcile component and aggregate Warnings inventory claims from the combined
  evidence. Keep unsupported API forms and remaining differences explicit.

**Exit:** all supported warning components have current behavior evidence; the
combined diagnostic/CLI matrix passes with no unexplained output differences;
valid warning-bearing grammars still generate executable native parsers; failure
cases have correct status/output/generation behavior. Update phase status only
when this group and the common gates are complete. Individual warning repairs
are not separate Next up milestones.

## Phase 2 — Generated parser semantic and runtime behavior (complete)

Completed 2026-12-13: [execution matrix, fixes and native boundaries](generated-runtime-execution.md).

**Outcome:** supported grammar features execute correctly through generated
Crystal parsers, beyond table-shape or internal API comparisons.

Start with the resume gates, then inspect native Generator::Crystal and Runtime,
source context/output/action consumers and existing execution probes. Create the
shared execution corpus before fixing individual gaps. Follow through values,
locations, parameters, supported hooks and failure/recovery as one capability;
reuse completed diagnostics/table evidence. Record any unsupported path explicitly.

Work as one group:

- Trace remaining changed grammar/context/output consumers into native codegen
  and Runtime. Reuse completed action selection, parameter and reference evidence.
- Cover semantic values/tags, locations, midrule/parameterized actions, parameter
  forwarding and supported code/hook projections as integrated execution paths.
  Inspect existing runtime error/recovery APIs and include supported paths.
- Exercise success, empty productions and failure/recovery with shared programs;
  check values, observable action/hook order, locations and parse outcomes in both
  grammar frontends and generated lexer modes. Include representative grammars.
- Resolve runtime/codegen gaps found by execution and record deliberate native
  syntax/output boundaries; source C emission is outside the target. Inventory
  claims must distinguish grammar semantics from native implementation APIs.

**Exit:** the execution matrix covers supported semantic/runtime paths and
representative grammars; discovered behavior gaps are fixed or explicitly scoped
with evidence. Existing fingerprints and established runtime baselines do not
regress. No new bitmap storage experiment or deferred resolver audit is included.

## Phase 3 — Parser analysis reports and IELR visibility (complete)

Completed 2026-12-16: [integrated reports, CLI matrix and native boundaries](analysis-reports.md).

**Outcome:** users can inspect grammar, conflicts and LALR/IELR state decisions
through coherent native reports and CLI report selection.

Work as one group:

- Inspect changed Reporter/Tracer/context/option surfaces and carry-forward
  annotation formatting/binding boundaries from the state-analysis closeout.
- Integrate grammar/rule/terminal/precedence/state/conflict reports with richer
  IELR annotation visibility. Reuse reconciled state algorithms; do not reopen
  their completed audits without new evidence of a report dependency or defect.
- Verify report selection, file/stdout routing, ordering, identifiers and complete
  text for shared LALR/IELR grammars; preserve supported native format differences
  explicitly rather than normalizing discrepancies out of comparisons.

**Exit:** complete report fixtures and CLI integrations explain the same scoped
analysis decisions as source; identifiers/counts agree with generated behavior;
intentional textual/native boundaries and aggregate reporter claims are accurate.

## Phase 4 — Parity tooling and evidence signoff (complete)

2026-12-19: [strict import and exact engine rebuild](porting-discovery-rebuild.md),
then [evidence/fresh-clone acceptance and canonical SQLite adoption](porting-adoption.md).
All four queued phases are complete. Future phases start from the canonical
worklist and native boundaries; the resolver re-audit remains deferred.

**Outcome:** reliable discovery/reconciliation can support reviewed parity claims
without treating native regression success or empty discovery output as parity.

Work as one group:

- Apply the explicitly invoked `porting-parity` skill. Verify the resolved CLI
  supports Ruby/Crystal native discovery, typed extraction and SQLite. Produce a
  separate migration candidate preserving the regex ledger until review.
- Preserve the supported Ruby discovery-only contract: lexical test occurrences,
  runtime-provider diagnostics and absent callable signatures. Full-scope discovery
  now passes; keep meaningful entities and omission/failure detection in the gates.
- Generate a separate native candidate, review scope/kind/ID mappings against the
  regex baseline and preserve curated decisions. Do not silently replace IDs.
- Run reconciliation and independent signoff with meaningful source/native facts;
  reconcile remaining differences and record reproducible environment limits.

**Exit:** reviewed migration/evidence demonstrates coverage and detects drift;
ledger references/statuses are justified and adversarial checks consume real
entities. SQLite adoption is complete; broad parity claims remain blocked by the
explicit discovery-only and native behavior boundaries. This phase does not authorize a vendor or dependency update.

## Phase 5 — Linked grammar diagrams (complete)

Completed 2026-12-19: [native implementation, scoped source comparisons and receipt](linked-diagrams.md).
The worklist review found text-only native diagram output despite source-linked
SVG support. The completed capability spans section grouping, forward/reverse
navigation, midrule exclusion, escaping, native SVG layout and real CLI execution.

Eight full scoped observations match per grammar frontend; generated parsers
execute eight nonempty/empty parses across both frontend/generated-lexer modes.
The class and audited entrypoint rows remain partial for explicit native SVG,
section-record and Ruby template/API boundaries. The scoped verification receipt
is not promoted into whole-method completion. Shared gates and source tests pass.


## Phase 6 — Source files, spans and diagnostic formatting (complete)

Completed 2026-12-19: [public contracts, integrated consumers and receipts](source-locations.md).
The worklist review found missing direct file/location evidence and concrete split,
range, newline and IO-display gaps. The completed phase integrates their public
APIs with lexer/parser/evaluator/warning diagnostic consumers. Fifty-five direct
observations and the existing full diagnostic/directive/trivia/terminal/declaration
matrices pass. GrammarFile#lines was completed through verified evidence; eleven
other public API/class rows remain partial at explicit native type/integer bounds.
All shared native gates pass; no resolver lookup re-audit or reference update occurred.


## Phase 7 — Grammar-root code and hook projections (complete)

Completed 2026-12-19: [source-shaped fields, migration and execution evidence](grammar-projections.md).
Hook tokens and initial/union wrappers preserve source metadata; percent code
uses source strings; setter behavior and generator consumers share that model.
Twenty complete observations match per frontend and all 192 native runtime parses
and six source C trace oracles pass. Code value equality was completed through
verified evidence; broader class/record/constructor/reference domains remain partial.
Library getter migrations and native adapters are documented; shared gates pass.

## Phase 8 — Lexer-token display, metadata and validation (complete)

Completed 2026-12-20: [public APIs and integrated consumers](lexer-tokens.md).
Token IO display and location aliases agree; malformed tag slicing is source-shaped.
The consumer matrix caught decimal interpretation of leading-zero integer lexemes;
both frontends now convert as source octal and reject invalid digits eagerly.
Sixty-seven paired observations and three explicit boundary outputs per collector,
six native specs and 90 unchanged upstream examples pass. Tag member has verified
completion; twenty-one reviewed API/class rows retain explicit native boundaries.
Shared gates and existing declaration/string/generated-lexer consumers pass.

## Phase 9 — Declaration-code records and consumers (complete)

Completed 2026-12-20: [TDD, canonical records and integration evidence](declaration-code-projections.md).
Printer setters and public printer/error-token array replacement preserve source
identity through evaluation, preparation and binding. Seventy-four complete paired
observations pass in both frontends; eight generated programs execute 48 parses
and 16 repair probes. Shared gates, 192 existing runtime parses and six source C
trace oracles pass. Twenty-one reviewed rows remain partial at explicit native
record/Struct/runtime boundaries; no resolver selection algorithm was changed.
Next is the queued auxiliary-code output phase with its first regression and exits.

## Phase 10 — Auxiliary code projections and output (complete)

Completed 2026-12-20: [Red/Green, shared storage and consumer evidence](auxiliary-code-projections.md).
Aux text/metadata is canonical; root writers/readers and native rendering share it.
Five Red/Green specs cover edits, clearing, metadata and overridden-reader storage;
21 scoped observations agree per frontend. Four native and one source C program
execute post-consumer edits. The prologue writer has verified completion; eight
broader API/class rows retain native limits. Shared gates, 206 unchanged upstream
Output/Parser examples and the 192-parse runtime replay pass. Next is the queued
parameterized-rule constructor/lowering phase with its first Red and exit checks.

## Phase 11 — Parameterized rule declaration contracts (complete)

Completed 2026-12-20: [constructor, lowering and execution evidence](parameterized-rule-contracts.md).
The source is_inline keyword integrates through evaluation while preserving native
flags; Unicode inline replacement uses character offsets. Five Red/Green specs,
24 complete scoped observations per frontend, eight native and two source C parses
pass. The typed inline query has a completion receipt; six rows remain partial
and four imported RHS/display statuses retain historical scope. Shared gates,
196 unchanged source examples and the 192-parse runtime replay pass. Next is the
programmatic registry lifecycle phase with its first alias-identity regression.

## Phase 12 — Programmatic parameterized registry edits (complete)

Completed 2026-12-20: [identity, lifecycle and consumer evidence](parameterized-registry-projections.md).
Root registry/helper views now share the stored resolver's current array; source
inline-cycle validation runs before expansion. Six Red/Green specs, 21 complete
scoped observations per frontend, twelve native and three source C parses pass.
The registry getter has a completion receipt; eight broader rows remain partial.
Cache/lowered-state retention and existing selection outcomes are explicit. Shared
gates, 196 unchanged source examples and 192 runtime parses pass. Next is the
feature-flag reader/directive/inference/consumer phase with its first Red and exits.

## Phase 13 — Source bare feature-flag readers (complete)

Completed 2026-12-20: [reader, directive, inference and consumer evidence](grammar-feature-flags.md).
Bare Boolean readers coexist with native predicates; library/warning/template
consumers use source reader dispatch. Eight Red/Green specs, 27 complete scoped
observations and nine CLI results per frontend cover state and inference.
Twelve native and three source C parses compare generated location execution.
The typed inference method has a current completion receipt; broader Grammar and
rule reference domains remain partial. Shared gates, 241 source examples and the
192-parse runtime replay pass. Makefile now honors explicit cache overrides.
Next is normalized-rule replacement and independent index/query lifecycle.

## Phase 14 — Normalized rules and lookup-index replacement (complete)

[Identity, query, state and execution evidence](normalized-rule-projections.md).
Typed rules/index setters retain canonical supplied collections independently;
explicit fill appends and now returns the current rules array. Three recorded
Reds lead to four passing contract specs plus two native boundary specs. Sixteen
complete paired observations include six LALR/IELR graphs; generated programs
exercise copied stores, index-only selection and cloned actions with fresh fill.
Six ledger rows remain partial for explicit Hash/unresolved/dynamic domains.
Next is the pre-prepare rule-builder registry and its replacement-array Red.

## Phase 15 — Rule-builder registry contracts (complete)

[Identity, preparation, lowering and execution](rule-builder-registry.md).
The typed setter retains assigned array/builders; current-array helper returns and
factory linkage have direct evidence. Inline expansion replaces the registry;
pre-prepare edits drive 39 paired observations, sixteen LALR/IELR graphs and
four source C / sixteen native parses. Seven scoped rows remain partial for
freezing, dynamic/foreign inputs, Int32 and repeated-preparation boundaries.
Next is type declaration replacement and tagged lowering/execution.

## Phase 16 — Type declaration registry contracts (complete)

[Identity, tagged lowering, state and execution](type-declaration-registry.md).
Typed replacement preserves array/record identity; ordered nil/duplicate tags and
helper appends feed one preparation. Thirty-nine shared observations include
sixteen LALR/IELR graphs. Two full synthetic reference-tag metadata boundaries
remain separate; four source C and sixteen native parses exercise effective tags.
Three reviewed rows stay partial. Next is locationless synthetic tag contracts.

## Phase 17 — Locationless synthetic tags (complete)

[Construction, reference provenance and located consumers](synthetic-tag-locations.md).
Two Reds lead to optional Base locations, nil synthetic reference tags and explicit
located-consumer guards. Forty-one paired observations retain full metadata and
eight LALR/IELR graphs. Four source C / sixteen native parses cover ordinary,
parameterized, inline and midrule actions. Earlier raw boundary fixtures remain
historical; current type integration now matches source provenance. Fourteen rows
remain partial for documented native exception/input domains. Next is Empty tokens.

## Phase 18 — Locationless empty-production tokens (complete)

[Construction, adapters, nullable/FIRST and execution](locationless-empty-tokens.md).
A constructor Red leads to an optional Empty site and six focused specs. Thirty-six
paired observations include fourteen LALR/IELR graphs; two complete nil-location
error boundaries remain separate. Eight source C / thirty-two native parses cover
empty/nonempty explicit, parameterized, inline and factory rules. Six reviewed rows
remain partial. Next is source Integer-valued token construction and consumers.

## Phase 19 — Integer-valued tokens and consumers (complete)

[Integer storage, lexer decoding and numeric consumers](integer-token-values.md).
Six Red stages lead to numeric/nil/wide construction, decoded lexemes, canonical
numeric diagnostics and raw string alias kind. Fifty-nine full observations include
ten state graphs; six CLI cases and four C / sixteen native parses cover codes and
conflicts. Four full range/exception boundaries remain separate. Six rows stay
partial; the full-port goal continues with strict declaration syntax errors.

## Phase 20 — CLI define values and input lifecycle (complete)

Completed 2026-12-22: [complete paired option/lifecycle, CLI and execution evidence](cli-lifecycle-contracts.md).
Canonical nullable defines, split-once literal values, parser reuse/retention,
derived header/report names and explicit-empty optional arguments match source.
Forty-three shared observations and thirteen option boundaries cover each frontend;
seventeen CLI workflows and ten CLI boundaries include actual LALR/IELR generation;
four define modes execute in source C and sixteen native parsers. Nine reviewed
rows are partial and `Grammar#ielr_defined?` has verified completion evidence.
Next queued phases: [CLI command/reporter/tracer contracts](cli-report-api-contracts.md)
and [full acceptance/ledger closeout](full-acceptance-closeout.md).

## Phase 21 — CLI command, logger, reporter and tracer contracts (complete)

Completed 2026-12-22: [command workflow, public helpers, receipts and boundaries](cli-report-api-contracts.md).
`Lrama::Command` now mirrors the source workflow and CLI delegates to it; Logger,
Reporter and Tracer expose source keyword APIs alongside native Hash adapters;
five public tracer subclasses exist and verify against source. Seventy shared
observations per frontend and five explicit boundaries pass; ten methods complete
through Porting evidence at revision 358. Next is the queued [full acceptance and
ledger closeout](full-acceptance-closeout.md).

## Phase 22 — Full acceptance and ledger closeout (complete)

Completed 2026-12-22: [final classification, fixes, clean-clone and gate evidence](full-acceptance-closeout.md).
Residual Context/Output/Racc/parser/test/doc/namespace occurrences are reviewed
through Porting: revision 2079 has missing 0 (244 ported / 1,449 partial / 248
intentional divergence / 41 skipped). Regenerated the stale tracked SQL example
parser, fixed nullable-location audit probes, corrected the EOF-repair declaration
fixture from direct source C evidence, and qualified full upstream/native/
integration/sample/clean-checkout gates. See [residual API boundaries](residual-api-boundaries.md)
and [receipts](../receipts/full-acceptance/README.md).

## Checkpoint history

Historical implementation checkpoints, retained from the live plan; current focus
and next actions belong only to [Where we are](../parity.md#where-we-are).

- **Last checkpoints:** `f1e2316` parameter contracts; `8e44ca5` aux projections; `8dbbd56` declarations; `ef3e4be` workflow; `01dbbb9` lexer tokens; `6719d07` root projections; `8ee0ea1` source locations; `4445348` linked diagrams; `3ee46ac` SQLite adoption; `5c2ffc9` strict transfer; `0d10fc1` identity review; `6f8877c` porting retry; `98a28a0` report phase complete; `205b1c6` runtime; `9398dfe` diagnostics;
  `c9714e6` feature-sized phases; `f3f8f06` implicit-empty diagnostics.
