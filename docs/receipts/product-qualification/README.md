# C6 supported-product qualification — complete

C1-C6 are complete at their recorded native boundaries. The matrix contains
**144 current supported passes**, eight pinned-main controls, 12 explicitly
labelled unprofiled fallback controls and 24 explicit rejections, with no unknown
cells. [Matrix](matrix.json), [supported scope](../../generator-qualification.md).
Both actual grammar frontends pass all 61 core requirements and 13 additional
grammars; actual Logos also passes 20 random + 10 pattern grammars (seed 1000).
[Default](oracle-default.md), [Logos](oracle-logos.md).

Final lint passes 280 files; default/Logos each pass 1,895 specs. The actual final
`make -j1 spec-crg` aggregate passes, including C1-C5 controls, C6 primitive/stateful
checks, fresh sample-directory generation and tracked example snapshots.
Native types, params/CLI lifecycle, 15 LAC/iCalendar specs, Ruby/C runtime hook
controls and profiler integration pass. [Gates](gates.json), [inputs](inputs.json).

[Fresh acceptance](fresh.json) passes actual locked-dependency install, CLI build/
help, forced legacy sample regeneration and execution, regenerated example builds,
MiniLang/iCalendar valid/invalid inputs and actual JSON parser rejection status.
The isolated real SQLite audit passes [all 1,982 rows](inventory.txt), with the
same 17 provider warnings. Root inventory retains exactly nine missing Command-IO
references; its store/stash and all vendor pins remain preserved. No Ruby ledger
claims or ordinary parity counts change.

Repeated cold/warm generation/parsing, allocation and table/state/source-size
measurements follow explicit semantic comparisons.
[Report](performance-report.md), [data](performance-results.json),
[raw/projection comparison](performance-compatibility.json). Existing diagnostic
presentation extensions remain explicit. These fixed workloads on one host do
not prove universal equivalence, capacity limits or a speed improvement. General
PSLR profile-scanner equivalence is not claimed for unprofiled Logos controls.

The next queued port review is Command failure/input ownership on main, as scoped
in the canonical plan. Convenience APIs and the resolver re-audit remain deferred.

## Findings and Red/Green history


Baseline at `7cb9169`: preflight, lint (277 files), 1,861 specs pass. Root
inventory retains exactly the nine known missing Command-IO references; preserve
its shared store/stash. No ledger mutation or vendor update is made.

## Executed Red

`TMPDIR=$PWD/temp/c6-tmp CRYSTAL_CACHE_DIR=$PWD/.crystal-cache bash spec/integration/crg_frontend.sh`
with executable backend identity assertions fails at the first Logos driver:
[actual failure](backend-red.txt). It was compiled without the Logos flag and
reports `Generated backend mismatch: default`. Four affected driver builds required
correction; parser-only compile success was insufficient execution evidence.

At that checkpoint, compatibility, matrix, performance, fresh-checkout and shared
gates were still pending; it was not C6 acceptance.

## Oracle frontend Red

The C5 runners passed the unrecognized `-Duse_logos_grammar_lexer` flag.
`native --frontend` now exposes the actual compiled grammar frontend. Building
with the former flag and requiring Logos fails with [requested Logos / compiled
default](oracle-frontend-red.txt). Both maintained runners now require the actual
identity and use `-Duse_logos_lexer`. Prior C5 Logos-labelled reports describe
default-frontend execution. Corrected Logos qualification, pending at this Red
checkpoint, is now recorded in the reports above.

Pinned main predates LAC. Its ordinary controls have no LAC implementation;
current none/full modes compare against its non-LAC traces, with an executable
assertion of every current parser's `LAC_ENABLED` constant. Initial exploratory
runs passing an ignored LAC define to main are not counted as LAC coverage.

## Unsupported configuration Red/Green

`crystal spec spec/product_configuration_spec.cr` records 34 examples with 12
contract failures: explicit unsupported PSLR LAC settings returned without an
error. [Red](configuration-red.txt). After grammar validation rejects these
requests, all 34 examples pass. Existing default/full aliases and ordinary
LALR/IELR none/full modes remain controls. No existing assertion was removed.

The first primitive `.y` fixture used a trailing type for two declarations,
which binds only the last token. That compile/setup failure is corrected by
separate explicit declarations; it is not counted as behavioral Red. Matrix
qualification is still in progress.

[Supported-domain interpretation and commands](../../generator-qualification.md).

## LAC diagnostic boundary in the expanded matrix

The initial expansion incorrectly reused full-LAC expected diagnostics for
`none`. Exactly one row differed (`a b c`): the non-LAC expected-token helper
excludes EOF, reporting `syntax error` / `error:C:[]`; full LAC reports expected
EOF. `ParserCore#expected_tokens` at pinned main `c4155c4` and current source
both explicitly exclude EOF on the non-LAC path. This is preserved ordinary
behavior, not a new runtime defect. The separate C6 non-LAC expected trace
records only that source-derived distinction; all existing C2 full-LAC and
recovery assertions remain unchanged. This probe is not behavioral Red.

The stateful recovery fixture also retains the established two error-token shift
hooks before the bad lookahead is discarded (the same sequence covered by C2's
recovery traces). Its initial hand expectation omitted the second hook. The
runtime syntax-error branch and maintained C2 trace confirm both shifts; the new
complete expectation now includes them. No runtime recovery change is made.

## Benchmark representation/setup boundary

Pinned main has no generated `result` API. Both benchmark versions use the same
read-only accepted-stack-value observer, restricted to the workloads' Int32
results; no baseline implementation is modified. Status, values, full actions
and diagnostics must agree before measured runs start. Preparatory compiler
failures (JSON literal rendering, the absent API and serialization of an uncast
legacy value union) are setup failures, not behavioral Red or timing results.

The benchmark's first raw-proof comparison stopped before timings: pinned main
prints numeric token ID `258` and has no diagnostic-label support (its runtime
contains an explicit location-label TODO); current emits `NUM` and a `0...1`
label. These existing presentation extensions are retained, not reverted or
silently ignored. Both versions now report the actual error-token Location
through the same observer. On the fixed ASCII workloads it is `0...1` on both.
The comparator requires these exact raw presentation differences and identical
status, value, action order and observed error positions before timings begin.
The resulting compatibility record keeps both raw records and their explicitly
mapped semantic projection. This does not claim raw diagnostic equivalence or a
speed improvement. No runtime diagnostic implementation changes are made.

## Fresh sample-directory workflow Red/Green

Fresh forced `samples-ruby-gen` failed because its leaf C-file rule did not
create the output directory before the Ruby generator wrote a header. The new
maintained `spec/integration/sample_generation.sh` reproduces the same failure
with a unique initially absent output directory. [Red](sample-directory-red.txt).
An order-only directory prerequisite fixes the leaf rule; all four C/header
pairs and binaries now build. [Green](sample-directory-green.txt). The regression
runs in `spec-product-smoke` and hence in `spec-crg`. This is a build-workflow
contract failure, not a parser behavior failure. Final fresh/aggregate checks
remain required after this repair.

## Tracked example generation

The documented-generation snapshot contract detects stale MiniLang formatting
and iCalendar tables/scanner data in the tracked parsers. [Red](example-snapshots-red.txt).
The tracked artifacts are refreshed from current source; [snapshot Green](example-snapshots-green.txt)
and all [15 maintained LAC/iCalendar specs](regenerated-lac-ical.txt) pass with
unchanged assertions. The snapshot control is part of product smoke/CRG gates.
It normalizes output-relative runtime require paths and trailing whitespace only.
An initial fresh command omitted iCalendar's documented `-e`, producing a parser
with recovery off; that setup mistake and its three failing recovery specs are
not recorded as runtime Red. The corrected command retains recovery and passes.
