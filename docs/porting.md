# SQLite parity workflow

The inventory path in `porting.json` selects the local canonical Porting ledger.
This branch uses ignored `plans/ergonomics/project/`, with its own adjacent
`plans/ergonomics/receipts-local/`. The preserved `plans/project/` and
`plans/receipts-local/` belong to earlier main/stashed work and are untouched. The committed
[JSON export](../plans/inventory/ruby_baseline.json) seeds a missing store and
makes changes reviewable. Original regex TSVs and their decision provenance are
frozen migration history. They are not parallel working ledgers.

## Toolchain and daily gates

The tested build is recorded in
[toolchain.json](../plans/inventory/porting-migration/toolchain.json).
Until a compatible release is reviewed, configure this host with:

```bash
export PORTING_BIN=/Users/dominic/.codex/worktrees/ruby-discovery/porting/bin/porting
export PORTING_GRAMMAR_DIR="$HOME/.cache/porting/v0.1.3/darwin-aarch64/grammars"
make inventory-preflight
make lint
make test
make inventory
```

The preflight validates the actual binary and Ruby/Crystal grammar hashes and
native/SQLite/process capabilities. A different release requires an explicit
identity/toolchain review. There is no automatic dependency or reference update.
The current verified grammar hashes are for macOS ARM64.

`make inventory` tests configured-path isolation and rejection of existing drift,
initializes only absent configured stores, audits all 1,982 source
occurrences and implementation/test/documentation paths, requires clean tracked
vendor files, checks the source pin and discovery baseline, and compares the
entire SQLite export with the committed seed. Existing store changes are never
silently reset. Export reviewed changes before committing them:

```bash
ruby scripts/porting.rb export --out plans/inventory/ruby_baseline.json
make inventory
```

`porting.json` is the structural CLI configuration. The wrapper also loads
[the reviewed policy/profile](../plans/porting-workflow.json), resolves Ruby and
Crystal executables and versions, and writes the effective configuration to
`temp/porting/config.json`. Porting fingerprints the executables, declared input
files, profile, checks, outputs and collected/executed test counts. The stable,
private staging directory lives outside both roots under `/private/tmp/`.
The wrapper honors `porting.json` for every operation, including initialization
and export. Explicit directory overrides used by isolated adoption checks remain
independent of the configured daily store. The wrapper adapts paths; Porting owns
all ledger and evidence operations.
Direct completion commands must use that effective configuration.

## Historical claims and new completion

All 226 imported `ported` rows preserve their original notes and evidence.
Import does not turn them into current completion receipts. The first Counter
receipt certifies only its existing integer increment contract: nine source and
nine native boundary cases, each observing four returned values. Both collectors
must reproduce the pinned Ruby oracle before reporting passing counts.
The profile covers both implementations, both collectors, seeds, oracle and
policy configuration. It does not certify broader Grammar APIs or Ruby callable
signatures. Ruby discovery remains source-only; provider/runtime diagnostics
remain visible and lexical examples are not runtime test counts.

The committed [receipt archive](../plans/receipts/counter/README.md) preserves the
original project identity and proof. Fresh initialization creates a different
project identity; archived receipts cannot certify it automatically. Reverify
in that checkout. Local receipt databases live in ignored `receipts-local/` beside the selected
project store (on this branch, `plans/ergonomics/receipts-local/`).

For an exact ID with a reviewed policy, use the CLI request schemas through the
wrapper. Read the CLI ledger and current revision directly after running the
inventory gate:

```bash
"$PORTING_BIN" inventory --config temp/porting/config.json
ruby scripts/porting.rb verify --request temp/verify.json
ruby scripts/porting.rb complete --request temp/complete-preview.json
ruby scripts/porting.rb complete --request temp/complete.json
ruby scripts/porting.rb export --out plans/inventory/ruby_baseline.json
```

Requests carry `version: 1`, the exact ID and current `expected_revision`.
Verification names both `counter-source` and `counter-native` check IDs.
Completion names the returned `evidence` SHA-256 and an `operation_id`; preview
with `dry_run: true`, then apply with `false`. New behavior needs its own reviewed
policy, real tests and references before `complete`. Store mutations use Porting,
never hand-edited export statuses. Archive the resulting receipt and completion
record with the feature; then export, run gates and commit together.

## Reproduce adoption acceptance

```bash
make porting-adoption
```

This replays strict migration provenance, then exercises the complete reviewed
candidate in isolated stores and real local clones. It checks export equality,
source/native execution, completion preview/application, fresh-clone verification,
missing receipt rejection, source/target staleness, corrupted behavior, omitted
entities, missing references and declaration/body-only vendor drift. Mutations
occur only in cloned files. Raw envelopes, stores and logs stay under `temp/`.
The independent reconciliation snapshots retain Ruby's discovery-only boundary;
structural findings and native regression success do not prove complete parity.

`make porting-worklist` regenerates real source/native reconciliation under
`temp/porting/` and lists twenty tracked structural candidates. Review existing
code and native boundaries before turning any mapping gap into a behavior phase.
Reconciliation does not certify completion.

The historical regex gate remains available as `make inventory-legacy`, with
`PARITY_SKILL_DIR=$HOME/.codex/skills/cross-language-crystal-parity` on this host.
Do not refresh those TSVs or make new decisions there.

## Additional scoped verification profiles

`PORTING_WORKFLOW` selects a reviewed workflow JSON file for the wrapper; the
Counter profile remains the default. The selected profile is serialized into the
effective configuration and fingerprinted by Porting. For linked-diagram semantics:

```bash
PATH="$HOME/.local/share/mise/installs/ruby/latest/bin:$PATH" ruby scripts/audit/prepare_diagram_verification.rb
export PORTING_WORKFLOW=plans/diagrams-workflow.json
# Use mise Ruby for the wrapper and its source check; then verify with the current revision.
PATH="$HOME/.local/share/mise/installs/ruby/latest/bin:$PATH" ruby scripts/porting.rb verify --request temp/verify.json
unset PORTING_WORKFLOW
```

Preparation stages the exact installed railroad_diagrams 1.1.0 and REXML source
under `temp/`; receipt inputs capture those bytes rather than assuming a gem
version proves behavior. The source/native collectors compare the committed
scoped oracle before reporting eight passing cases each. This profile verifies
the documented section/navigation contract; Diagram rows remain partial for
native layout/record and unsupported Ruby API boundaries. Do not use `complete`
to turn this scoped receipt into a whole-method parity claim.


The source-file/location workflow is selected with
`PORTING_WORKFLOW=plans/locations-workflow.json`. It needs only the declared
source/native files and standard libraries; its collectors execute 55 complete
observations each. Its completion policy certifies `GrammarFile#lines` for native
UTF-8 text, including cache/mutation behavior. Broader Location/type/integer-domain
claims remain partial. Use fresh revision/evidence requests, preview completion,
apply it, archive its records and export as in the daily workflow.


`PORTING_WORKFLOW=plans/projections-workflow.json` selects grammar-root projection
verification. Its collectors execute twenty complete observations each, capturing
source library, native/dependency sources, fixtures and policy. Its completion
policy covers typed `Grammar::Code#==` value equality; broader root/wrapper API
rows remain partial. Getter migrations and native record/hash conventions are
recorded in [the projection contract](../plans/parity/grammar-projections.md).

`PORTING_WORKFLOW=plans/tokens-workflow.json` selects lexer-token verification:
67 complete paired observations and three explicit source/native boundary outputs
per collector. Its policy certifies only String `Tag#member` slicing and empty-input
messages; wider token classes and constructors remain partial. Boundary assertions
are included in executed counts, and their outputs are preserved separately.

`PORTING_WORKFLOW=plans/declarations-workflow.json` verifies 74 complete direct
record/metadata/mutation/binding/translation observations per collector. The
Printer policy is scoped evidence; Printer and the other reviewed class/API rows
remain partial for broader native/Ruby Struct domains. Do not run `complete` for a
whole-class claim on this evidence. `make spec-declaration-code` separately builds
and executes native repair consumers across both frontend/generated-lexer modes
and LALR/IELR; those executions are not included in the direct receipt counts.

`PORTING_WORKFLOW=plans/auxiliary-workflow.json` selects auxiliary-code verification.
Twenty-one scoped observations per collector cover full auxiliary field snapshots and
setter results, plus explicit snippet presence/order from the actual source/native
renderers. They do not equate complete C/Crystal output. Its exact completion
policy covers `Grammar#prologue=` for native UTF-8 String/nil assignment; other
class/API/integer-domain rows remain partial. `make spec-auxiliary-code` separately
compiles and executes four native parsers and one source C parser after aux edits;
those executions are excluded from direct receipt counts.

`PORTING_WORKFLOW=plans/parameterized-workflow.json` verifies 24 complete scoped
constructor/RHS/declaration/lowering observations per collector. Its exact policy
covers the typed Boolean `Parameterized::Rule#inline?` query. Constructor/type and
broader lowering domains remain partial; existing imported RHS/display statuses
retain their historical scope and are not whole-method completion receipts.
`make spec-parameterized-contracts` separately executes ordinary/Unicode inline
rules: eight native parses across four programs and two source C parses, comparing
complete stdout. These executions are excluded from direct receipt counts.

`PORTING_WORKFLOW=plans/registry-workflow.json` verifies 21 complete scoped
registry/return/alias/storage/lowering/cache-lifecycle observations per collector.
Its exact completion policy covers the root `Grammar#parameterized_rules` view
of the stored typed registry; helpers/validation/broader Grammar domains remain
partial. `make spec-parameterized-registry` separately runs twelve native and
three source C parses for replacement, injection and prepending. Probe/runtime
subprocesses are bounded; generated execution is excluded from receipt counts.

The [feature-flag profile](../plans/flags-workflow.json) and
[receipt archive](../plans/receipts/feature-flags/README.md) certify the typed
`Grammar#set_locations` contract with 27 complete source and native observations.
The bare-reader/API phase also compares nine actual CLI results per frontend and
executes source C/native generated location modes; those separate acceptance checks
are excluded from receipt counts. Broader Grammar and dynamic Ruby domains remain
partial. `CRYSTAL_CACHE_DIR` can now override Makefile's default for isolated gates.

The [normalized-rule profile](../plans/normalized-workflow.json) records sixteen
complete rule/index and LALR/IELR graph observations in source, default native
and compiled Logos checks. The profile captures the updated Logos main pin and
regex dependency sources. Its
[archive](../plans/receipts/normalized-rules/README.md) also records Red/Green,
source boundary probes and separate generated execution. Six reviewed ledger
rows remain partial for documented collection, Hash-default and unresolved-value
domains; verification evidence does not apply a new ported completion.

The [builder-registry profile](../plans/builder-workflow.json) compares 39 complete
source/default/Logos observations, including preparation and sixteen state graphs.
[Its archive](../plans/receipts/rule-builders/README.md) retains identity Red/Green,
execution and gate results. Source-only Ruby declaration mapping remains explicit;
seven reviewed rows stay partial, with no new ported completion.

The [type-registry profile](../plans/type-workflow.json) records 39 shared
source/default/Logos observations. Integration separately checks two complete
prepared-midrule snapshots, now matching source nil tag sites and excluded from
those historical shared counts. [Archived evidence](../plans/receipts/type-registry/README.md) also retains
generated execution, Red/Green and gates. Three reviewed rows remain partial;
existing Type/resolver historical claims are unchanged.

The [synthetic-tag profile](../plans/synthetic-tag-workflow.json) compares 41
complete source/default/Logos observations, retaining nil versus actual sites.
[Its archive](../plans/receipts/synthetic-tags/README.md) includes both Reds, lowering,
eight full state graphs and generated execution. The prior type-registry native
boundary fixture remains historical; current integration now matches the source
fixture. Native missing-location guards are explicit exception boundaries, and
fourteen reviewed rows remain partial without a new ported completion.

The [Empty-token profile](../plans/empty-token-workflow.json) records 36 complete
source/default/Logos observations including nullable/FIRST snapshots and fourteen
state graphs. Integration checks two full source/native nil-location error fixtures
separately, excluding them from shared counts. [Archived evidence](../plans/receipts/empty-tokens/README.md)
retains Red/Green and eight source C / thirty-two native empty/nonempty parses.
Six reviewed rows stay partial; no new ported completion is applied.

The [integer-token profile](../plans/integer-token-workflow.json) records 59 complete
source/default/Logos observations. Integration separately compares six real CLI
outcomes per frontend, generated execution and four full exception/range boundary
records. [Evidence archive](../plans/receipts/integer-tokens/README.md). Six reviewed
rows remain partial; the broader complete-port goal continues beyond this phase.

`PORTING_WORKFLOW=plans/command-io-workflow.json` verifies eleven shared Command
input/output observations in source/default/Logos. Nine exact error boundaries
per implementation and four actual CLI failures are compared separately by
`make spec-command-io`; generated execution covers two source C and twelve native
consumers. Three reviewed Command rows remain partial for broader IO, exception,
C/custom skeleton and public API domains. Do not apply whole-method completion.
[The review evidence](../plans/receipts/command-io/README.md) records fresh Red/Green,
verification, SQLite updates and acceptance gates.

`PORTING_WORKFLOW=plans/class-names-workflow.json` verifies 132 supported output
paths in source/default/Logos. Native checks also assert the exact derived class.
`make spec-command-class-names` separately checks the runtime namespace against
its explicit reserved policy and executes 528 typed parser invocations, plus a
source C control. These generated executions are excluded from direct verification
counts. Run/render Command rows remain partial; no whole-method completion is
claimed. [Evidence](../plans/receipts/command-class-names/README.md).

`PORTING_WORKFLOW=plans/semantic-names-workflow.json` verifies eleven source output
paths and eleven native naming contracts in each grammar frontend. Source does not
certify Crystal class semantics. `make spec-command-semantic-names` separately runs
44 typed AST consumers and four explicit opaque-prologue compile boundaries; those
executions are excluded from receipt counts. Run/render rows remain partial.
[Evidence](../plans/receipts/command-semantic-names/README.md).
