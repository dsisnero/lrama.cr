# Testing

## Running Tests

- Full suite:

  ```bash
  crystal spec
  ```

- Via Make:

  ```bash
  make spec
  make spec-all
  ```

## Test Conventions

- Test files are under `spec/` and use the `_spec.cr` suffix.
- Fixtures live under `spec/fixtures/**`.
- Golden reporter outputs are stored in `spec/fixtures/golden/*.output`.
- Integration-style grammar cases are grouped in fixture subdirectories
  (for example `spec/fixtures/integration/`).

## Writing Tests

- Add focused specs for changed modules (`grammar`, `state`, `runtime`,
  `reporter`, `warnings`).
- Prefer fixture-backed parser tests for grammar-level behavior changes.
- Update golden outputs when reporter format intentionally changes.

## Coverage

- No repository coverage gate is configured.
- Use targeted spec runs during development, then run full `crystal spec` before
  submitting changes.
- <!-- TODO: define explicit coverage expectations if needed -->

## Logos integration checks

Run `make spec-logos` to execute the full spec suite with the Logos grammar
frontend and compile the generated-lexer fixture with both backends. The latter
checks rule ordering, skipped tokens, longest matches, keyword mapping, values,
invalid input, repeated EOF, and the compile error for unsupported lexer states.
Its generated source and binaries stay under `temp/logos-integration/`.

Run `make test` as well to cover the default grammar frontend. See
[Development](development.md#optional-logos-lexer-backends) for the flags.

## Current upstream contract checks

`make spec-identity` compares Symbol::Id, nullable Type, source locations and
parser/resolver behavior with the pinned Ruby source. `make spec-precedence`
checks required constructor acceptance (including negative Crystal compilation)
and paired runtime behavior. Both keep scratch output in `temp/`; set `RUBY` to
an interpreter path when needed. These supplement the native `make test` suite.

`make spec-counter` compares nine four-value Counter sequences with the pinned
Ruby class, covering machine integer boundaries and 101-digit positive/negative
seeds. Native specs separately verify checked rule-ID consumption and large
midrule names. Building Counter uses Crystal's standard `big` library and GMP.

`make spec-actions` compares RHS/Binding/parameterized/inline Action metadata and
parser source spans with Ruby, then compares the complete declaration probe.
It uses the current checked-in upstream pin, accepts `RUBY`, and writes scratch
output to `temp/actions/`. Historical probe snapshots retain their original gaps.

`make spec-lowering` compares raw Rule/RuleBuilder Ids, per-occurrence locations,
LHS aliases, generated identity reuse and complete diagnostics against Ruby.
It checks the private upstream no-rules normalization guard directly; the historical
empty-rule-section parser discrepancy is resolved by `spec-declarations`, with
its original lowering intake preserved.
Scratch output is under `temp/lowering/`; set `RUBY` to choose an interpreter.

`make spec-declarations` compares ordered declaration nodes, spans, evaluated
effects and parser syntax/semantic errors. `make spec-terminals` compares 69
terminal redeclaration observations, including symbol reuse, metadata merging,
string aliases, code conflicts, EOF replacement and complete diagnostics. Both
use the pinned Ruby source and accept `RUBY`; scratch reports stay under `temp/`.

`make spec-characters` compares 97 exact character/code allocation snapshots with
Ruby using both default and Logos frontends. It checks escapes, collision errors,
parse/prepare phases, reserved numbering and repeated allocation. Native specs
separately verify checked Int32 overflow. Reports stay in `temp/character-codes/`.

`make spec-normalization` compares 29 precedence ordering/outcome/state snapshots
with Ruby, then independently asserts Ruby's frozen-array and native mutable-Array
contracts. Exact duplicate diagnostics are compared; malformed manual-metadata
exception text is retained separately in `temp/precedence-normalization/` logs.

`make spec-params` compares five raw parameter-array observations with Ruby and
compiles/runs ten generated programs across default and Logos lexers. Fixtures
verify constructor order, getters, parser action values and common reference
identity. Scratch source, executables and output stay in `temp/generator-params/`.

`make spec-strings` compares 61 exact lexical/parser/reference snapshots with Ruby
in both grammar frontends, then generates, compiles and executes an escaped-alias
parser. It covers raw strings, tag paths and typed refs; broader action literal/
line-comment exclusion remains separate work. Reports stay in
`temp/lexer-strings-tags/`.

`make spec-quoting` compares 25 quote/comment/reference, multibyte translation
and nested-body observations with Ruby in both frontends. Twelve native-only
Crystal interpolation/hash-comment cases are asserted separately. Generated
programs execute literal/escaped/nested interpolation and Unicode through both
generated lexers. Reports stay in `temp/action-reference-quoting/`. Earlier
action-body delimiter protection is covered by `spec-bodies`.

`make spec-bodies` compares 38 complete action/prologue/EOF capture snapshots
with Ruby in both frontends, asserts six native extension cases and executes
protected/interpolated generated programs with both generated lexers. Native
specs also guard lexer-DSL regex/literal capture. Reports stay under
`temp/action-body-lexing/`. Top-level grammar trivia is covered by `spec-trivia`.

`make spec-trivia` compares 41 trivia/lookahead observations with the pinned
Ruby lexer under five-second subprocess guards, then executes a generated
commented-LHS parser with both generated lexers. Scratch output stays under
`temp/lexer-trivia/`. Python 3 (standard library only) is also required by
`make test` and `make spec-logos`: malformed-comment specs run in a guarded
child executable so a regression fails instead of hanging the suite.

`make spec-directives` compares 426 complete directive token/error observations
with Ruby in both grammar frontends, compares eight native `%lexer` cases, and
executes the no-whitespace/comment-separated directive grammar with both
generated lexer backends. Reports stay under `temp/lexer-directives/`.

`make spec-rule-values` compares 41 complete Rule equality/display, prepared
rule, trace and diagnostic observations against Ruby in both frontends. Native
specs separately assert consistent hashing, default arrays and state Item
identity. Ruby's nil defaults and identity-based Hash contract are separately
asserted by the source adapter. Reports stay under `temp/rule-values/`.

`make spec-conflicts` compares 42 complete LALR/IELR observations with pinned
Ruby in both grammar frontends: per-state and total counts, raw conflict records,
selected reductions/shifts, resolved actions, exact reports/warnings and `%expect`
errors/status. Native specs also cover CLI generation gating, error-stream routing,
duplicate-rule lookahead sources, count invalidation and recursive IELR termination.
Scratch output stays in `temp/conflict-counts/`; select Ruby via `RUBY` if needed.

`make spec-transitions` compares 14 complete observations with pinned Ruby in
both frontends: symbol-number lookup, live/stale transition replacement, cached
metadata identity, predecessor identity, closure invalidation, full transition
and reduce rows, and includes/lookback/read/follow relations across seven grammars.
Native specs separately retain goto-follow metadata and transition rebuild behavior.
The IELR split case checks fresh reduction metadata; unsplit cases retain existing
lookahead arrays. Scratch output stays under `temp/state-transitions/`.

`make spec-annotations` compares 26 complete observations with pinned Ruby in
both frontends: distinct matrices and identity keys, shared insertion indexes,
stored/incoming dominance caches (including nil), local kernel order, wide kernel
indices and predecessor propagation. Ten IELR grammars compare every annotation
matrix, filter, kernel, transition and reduction, including nested rules, recursive
rules, precedence/nonassoc and token numbers above a machine word. Native specs
also check cyclic work-queue retries, mutation snapshots and split-state cache reuse.
The graph fixtures derive from the pinned `ielr/` and integration IELR examples;
C scaffolding is omitted. Scratch output stays under `temp/annotation-paths/`.

`make spec-origins` compares 28 complete observations with pinned Ruby in both
frontends: ordered/deduplicated origins and dependencies, shared cache reuse,
independent reconstruction, distinct equal-ID state objects, a 2,000-position
chain, converging layers and transition-list invalidation. Ten existing annotation
fixtures compare every pre-split kernel's origins, ordered dependency relations,
final transitions/reductions and nonterminal enumeration. Native specs additionally
verify query counts, positive-dot/suffix filters and cache identity across passes.
Scratch output stays under `temp/item-origins/`.

## Integrated grammar diagnostics

`make spec-diagnostics` compares all eight warning components and their dispatcher
with pinned Ruby: 106 complete LALR/IELR observations and 34 CLI workflows in each
grammar frontend. CLI checks compare status, complete stdout/stderr and output
replacement, including failed validation and definition-driven IELR selection.
Nothing is filtered from diagnostic messages. Native option/help/template-error
formatting is covered separately from the byte-identical source workflows.

The target also checks combined warning stderr, compares generated source across
frontends and executes four generated programs with empty and numeric input. It
uses `temp/diagnostics/` and `temp/diagnostics-cli/`; prefer installed mise Ruby
when present or set `RUBY`. Source C and native Crystal output contents are not
compared. Component warning targets retain their original regression coverage.
Run Crystal integration targets sequentially when sharing `.crystal-cache`;
concurrent ECR compilation can race on cached object-file renames.

## CLI lifecycle acceptance

`make spec-cli-lifecycle` compares 43 complete option/lifecycle observations and
13 option boundaries per grammar frontend, 17 actual CLI workflows with complete
stdout/stderr and output/report projections, ten explicit CLI boundaries, and
stdin ownership. Four define modes (`default`, `lalr`, `ielr` and the literal
`lr.type=ielr,custom=value`) are compiled/executed in source C and sixteen native
parsers across both grammar frontends and generated lexer backends. Scratch files
stay under `temp/cli-lifecycle/`; set `RUBY`/`CC` to choose tools. See the
[completed lifecycle scope](../plans/parity/cli-lifecycle-contracts.md).

## CLI command and reporter/tracer acceptance

`make spec-cli-report` compares 70 complete Logger/Reporter/Tracer/sub-tracer/
duration/Command workflow observations per frontend and five explicit boundaries
(CLI-only tracer alias, profile gem modules, Command conflict exception and
header handling). Command workflow events, STDIN retention, output preservation,
report text and option routing are checked; source C template/header/profile gem
surfaces remain explicit boundaries. Scratch files stay under
`temp/cli-report-contracts/`. See the
[completed API scope](../plans/parity/cli-report-api-contracts.md).

## Generated semantic/runtime execution

`make spec-runtime-execution` requires Crystal, Python 3, a working Ruby (RUBY
override supported) and a C compiler (CC override supported). It runs 15 native
scenarios / 24 parses in each algorithm/frontend/generated-lexer combination:
eight programs, 192 parses. Complete native output is retained in
`spec/fixtures/runtime_execution/program.expected`; binary execution has a
30-second timeout and stderr must be empty. Three source grammar counterparts
produce six compiled C reference programs. Complete default/midrule/location/
recovery hook traces are compared, with syntax adaptations explicit in fixtures.
Other native-specific scenarios are asserted separately rather than normalized
into source equivalence. Scratch files stay under `temp/runtime-execution/`.
The release loop comparator is `scripts/benchmarks/runtime_execution.cr`; its
reproduction and limits live in `benchmarks/runtime_execution.md`.

## Integrated analysis reports

`make spec-analysis-reports` compares 294 complete report/annotation/deterministic
trace observations and 50 CLI workflows with pinned Ruby in each grammar frontend.
The corpus covers nine grammars in LALR/IELR, including split cores, nonassoc,
Unicode aliases, empty/midrule productions and SR/RR/duplicate-rule counterexamples.
Reports must repeat exactly without changing complete generated table vectors.
CLI comparisons include paths, selections, status, full stdout/stderr, report
contents and parser replacement. The native explicit-rule alias is tested
separately because of the pinned Ruby CLI wiring difference.

Eight generated programs across algorithms, frontends and generated lexer modes
check 40 parse outcomes and map every report state ID to the generated state count.
Crystal, Python 3 and working Ruby are required; `RUBY` overrides the preferred
installed mise Ruby. Scratch output stays under `temp/analysis-reports/` and
`temp/analysis-reports-cli/`. See [scope and native boundaries](../plans/parity/analysis-reports.md).

## Porting migration readiness

Use the tested full Porting build with its exact fixed Chiasmus pin; an older
release's capability flags alone do not establish source-identity coverage.
`PORTING_BIN=/path/to/compatible/porting PORTING_GRAMMAR_DIR=/path/to/grammars make porting-readiness`
now passes full Ruby discovery, both original-input repair reports, all complete
reviewed-copy strict imports, imported-candidate SQLite audit/export, meaningful
source/native reconciliation and omitted-declaration rejection.

The canonical regex extractor recovers physical origins for every original source
row. The independent review verifier checks hashes, origin/kind/name joins, every
original value, complete destination unions and missing-only occurrence expansion.
Setters and distinct receivers are reproduced by the provider fixture; nested
literal eval methods are inventory occurrences, not executed Ruby or typed proof.
Located source-projection and RSpec runtime diagnostics remain in the raw reports.

Raw envelopes/stores remain under `temp/porting-readiness/`. Current inputs and
provenance are in `plans/inventory/porting-migration/`; historical v0.1.3 data is
archived separately. The original regex ledgers are hash-checked unchanged. The live SQLite workflow
and `make porting-adoption` acceptance matrix are documented in
[the adopted workflow](porting.md). See
[exact toolchain, results and reproduction](../plans/parity/porting-discovery-rebuild.md).
