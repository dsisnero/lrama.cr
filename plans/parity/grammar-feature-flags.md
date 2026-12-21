# Grammar feature-flag views and consumers (complete)

Source `Grammar` exposes `locations`, `required` and `no_stdlib` accessors.
Native now supplies those bare Boolean readers alongside its existing predicate
readers and setters. Bare readers return stored fields directly, so overriding a
native predicate does not change the source-compatible view. Stdlib loading,
Required warnings and parser templates consume that view.

## Red and Green

`crystal spec spec/grammar_feature_flags_spec.cr` first failed compilation with
undefined `locations` (suggesting `locations?`). After adding the three readers,
consumer assertions produced three failures: predicate overrides incorrectly
controlled library loading, required warnings and generated location support.
Switching those consumers to bare readers makes all eight focused specs pass.
[Archived evidence](../receipts/feature-flags/README.md) retains both intended
Reds and Green; no assertion was weakened.

## Integration and scope

`make spec-feature-flags` compares 27 complete observations per frontend:
eight Boolean assignment combinations, sixteen directive/prepare/inference
cases, two real library merges and a predicate-override case. Payloads retain
flags before/after edits and preparation, setter/inference returns, every lowered
rule's references, exact warnings and library/lowered-rule contents or errors.
Location inference covers named/numeric/LHS references, protected strings/comments,
parameterized/inline actions, sticky explicit flags and initial-action exclusion.

Nine actual CLI cases compare exit status, full stdout/stderr, output existence
and explicit location-generation projections with source. C and Crystal output
text differ by language; the projection checks each template's concrete branch.
Three source C parsers and twelve native parses across four frontend/generated
lexer combinations compare complete stdout for disabled, explicit and inferred
locations, including actual generated parser flags, values, spans and status.
The C fixture supplies one-based columns to match native lexer coordinates; an
initial fixture mismatch was corrected without relaxing the full span assertion.

The workflow captures source library/templates, native/dependency code, audit
collectors, specs, fixtures, integration and Makefile configuration. Direct
verification counts cover the 27 observations, separately from CLI/execution.
Only typed `Grammar#set_locations` receives a new exact completion claim; broader
Grammar/directive/codegen behavior and dynamic Ruby domains remain scoped.

Native accepts Bool assignments; arbitrary Ruby truthiness is outside this
contract. Existing constructor, reflection, mutable-string, typed token/array,
Int32 and C/native API boundaries remain. Predicate APIs stay available, but
source-compatible consumers dispatch through bare readers.

## Gates and handoff

Makefile's cache default now uses conditional assignment, preserving its normal
path while honoring `CRYSTAL_CACHE_DIR`. A makefile probe recorded the ignored
override before and respected override after the change. This enables isolated
parallel compilation; it is separate from reader/consumer contract Red evidence.

Shared gates pass: lint 200 files; default/Logos suites 1,396 examples each;
build, Alys, Logos generated lexer, inventory and typed reconciliation/worklist.
All 241 unchanged source Parser/Grammar/warning examples pass. Directive and
declaration checks pass; diagnostics and the 192-parse runtime replay also pass.
Scoped receipt details are recorded in the archive and main plan. Next: [normalized-rule projections](normalized-rule-projections.md),
starting with replacement-array identity and the independent normalized-rule
index lifecycle before lowering/state/execution checks.
