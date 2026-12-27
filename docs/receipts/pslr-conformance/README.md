# C5 native PSLR qualification — complete

C5 recorded result: **all 61 native core requirements pass with LAC**, with no
failures, unknowns or exclusions. Default qualification executes 68 fixed + 200
random + 50 random-pattern grammars (seed 0); Logos executes 68 fixed + 20 random
+ 10 random-pattern grammars (seed 1000). Both also pass 13 maintained additional
grammars. [Default report](default.md), [Logos report](logos.md),
[61-row checklist](../../handoff/generator/C5-requirements.csv).

**Frontend evidence correction (C6):** the original Logos-labelled oracle and
runtime-projection builds used the unrecognized `use_logos_grammar_lexer` flag.
Those runs exercised the default grammar frontend. Their raw reports are
retained as provenance; corrected actual-Logos runs and executable frontend
identity checks pass in [C6 receipts](../product-qualification/README.md), including
[actual Logos](../product-qualification/oracle-logos.md) and
[fresh default](../product-qualification/oracle-default.md) reports.
The default-frontend catalog/fuzz results remain valid. Do not use the original
Logos labels as proof of frontend coverage.

Maintained gates at the C5 checkpoint pass: lint 277 files; default/Logos 1,861 specs each; 52 focused
C5 contracts; C1 controls, C2's 100 configurations, C3's 40 configurations /
1,060 real parser witness replays / 80 acceptance controls, C4's eight
configurations / 37 checks each, and C5's 48 generated configurations / 100 full
event traces. CRG/PSLR fixtures, native user types, parameterized contracts,
CLI lifecycle and 15 focused LAC/iCalendar specs pass.
[Gate records](gates.json), [input hashes](inputs.json).

The isolated real SQLite store [passes all 1,982 rows](inventory.txt), with the
same 17 provider warnings. Root inventory retains exactly the nine known missing
Command-IO references from the preserved shared store; it is not reported as a
passing root audit. The root store/stash, vendor pins, export and ordinary parity
counts remain unchanged. No new Ruby ported claims are made.

The C3 `.y` replay fixture now declares the same explicit token patterns
as its `.crg` counterpart, satisfying PSLR's missing-pattern contract while
retaining every witness assertion. Its initial [validation failure](c3-fixture-validation.txt)
is resolved by all 40 generated replays. The final aggregate `make -j1 spec-crg`
passes. The AppleDouble fixture-glob and missing Porting-environment failures
are setup failures, resolved by recorded reruns; neither is behavioral Red.

The [native model](../../pslr-conformance.md) defines the LR(1) path/scanner-prefix
products, parser/LAC timing, precedence/tie semantics, syntax mapping and explicit
proof boundaries. These results qualify the core catalog and executed seeds,
not every grammar, source C interface or dissertation extension. C6 compatibility
and performance qualification is next; convenience work remains deferred.

## Red/Green history

The comparator is ydah/lrama `5155ce7aecf3b7e16d91e79e7e4f81cb8382439c`.
The ordinary reference submodule and ledger counts are unchanged.

Baseline after C4: lint 265 files and 1,809 default specs pass. Root inventory
retains its known nine missing Command-IO references; its shared store/stash
are preserved. C5's initial six-example seed fails exactly four nullable-pattern
contracts. Expanded AST-nullability tests pass 32 examples after the intake fix.
This is not conformance acceptance.

The isolated pinned oracle selftest passes: 61 requirements, 55 definition cases,
134 hand inputs, two reference implementations agreeing on 218 grammars / 26,154
inputs, 90 mutant/requirement pairs, and the no-LAC mutation control. No oracle
source was changed.

The external adapter in `scripts/audit/pslr_conformance/` maps test syntax to
native declarations, projects real native tables/scanner rows, and compiles and
executes native generated parsers. It does not implement a reference scanner or
parser. At the first Red checkpoint, unsupported canonical generation exited 3
and was correctly recorded as unknown.

First reduced counterexamples, recorded before their repair:

- Dot consumes byte 10; the oracle's `lex-bytes` reduces to `.` with newline.
- `lex-dialect` reduces to `\w` with `a`; escapes `\d`, `\s`, hexadecimal and
  high-byte ranges are included as explicit byte-domain controls.
- `lex-no-pattern` reduces to `%token A` / `s: A` without a scanner declaration.

The initially opt-in regression path now forwards to normal specs:

```
crystal spec spec/deferred/generator_correctness/c5_byte_regex.cr
```

The first complete fixed run executes 68 grammars with LAC: **37 pass, 22 fail,
2 unknown** requirements; [report](fixed-red.md). The missing observations are
canonical mode and unused precedence reports. [Reduced failures](reduced-red.log)
are preserved in `spec/fixtures/pslr_conformance/` before their repairs.
The partial-path checker prints `pass` for unknown observations; those lines for
canonical mode and unused precedence are **not** Green evidence. The full report
correctly retains them as unknown. The byte-domain Red is seven failures.
Remaining C5 acceptance is pending; this checkpoint does not certify conformance.

The next run (68 fixed + 20 random + 10 random-pattern grammars, seed 0)
reaches 60 passing requirements, one failure (LR-07), no unknowns, and no random
differences. It also exposes layout-fallback error differences outside the named
requirement summary. Both must be repaired. Reduced [layout](layout-red.txt) and
[tied-context](tied-red.txt) Reds precede their repairs. The tied fixture needs
`n: X | X Y`: removing the shift makes it a pure reduction which reads no token,
and correctly removes the failure. Frozen full runtime events in
`spec/fixtures/pslr_conformance/runtime.json` come from the exact pinned reference
machine, not native output. They cover both success and error behavior.

The expanded default qualification is stopped after finding seed 29's scanner
mismatch. It is **not** a completed 200/50 run. The pinned shrinker tries 93
candidate grammars and reduces the failure to two tokens and two productions:
`A=/ba/`, `D=/[a-c]+/`, `D <~ A`, `s: n0 A`, `n0: D | n0 n0 n0`.
After the synthetic parser-token path `D D D D`, the scanner row selects `A`
for `ba` where canonical PSLR requires `D`. This is a table/profile path, **not**
an advertised concrete byte-input error witness. [External Red](paths-red.txt)
and [actual runtime token-path Red](paths-unit-red.txt) reproduce it before the
repair; [shrinker receipt](shrink-29.txt). The same-origin union approximation
must be replaced by paired LR(1) contexts followed along every successor path.

The paired LR(1) successor-path repair turns the reduced runtime probe Green.
It shares closure with real canonical generation and compares complete scanner
prefixes at every graph state, including pure reductions. All existing normal
assertions are retained: 1,859 specs pass, 50 focused C5 contracts pass, lint
277 files passes. Full 200/50 default qualification is restarted on this model;
the separate Logos seed and shared generated-runtime gates remain pending.
The [native model and syntax boundaries](../../pslr-conformance.md) describe both
finite products, LAC timing, legacy/context report distinctions and proof scope.

The next default run finds a canonical-only generation failure at seed 79 and
is stopped; it is not a completed 200/50 qualification. The reduction's known
lookaheads are all removed by precedence, but `acceptable_reduce_lookahead`
incorrectly falls through to unavailable LALR goto-follow caches. The initial
missing-key exception attempts to inspect a cyclic graph and itself exceeds
String's size limit. [Original native crash](canonical-generation-red.txt).

A generation-only shrinker tries 84 candidates and reduces this to
`canonical-empty-selection.y`: `s: n0 B`, `n0: %prec A | B`, with A below B in
parser precedence. The [temporary diagnostic override](canonical-diagnostic.txt)
only replaces missing-cache exception formatting; it neither supplies caches
nor changes parser/scanner choices. No Crystal parser builds run during this
shrink, and the oracle is unchanged. [Shrinker receipt](canonical-shrink.txt).
[Two direct normal-suite Reds](canonical-empty-red.txt) independently confirm
that exhausted selected lookaheads and an explicit empty canonical epsilon
snapshot both incorrectly consult goto-follow data. Repair and requalification
are pending at this checkpoint.

The empty-selection repair distinguishes an exhausted known set from missing
lookahead data and honors explicit canonical epsilon snapshots. The two added
Reds turn Green; 52 focused contracts, 1,861 default specs and lint 277 pass.
The reduced grammar is also in the independent frozen generated-runtime corpus.
The complete external/default, Logos and shared integration qualification is
restarted; C5 is still active until those checks and synchronization finish.

The corrected implementation now passes all 61 requirements with no unknowns or
exclusions on 68 fixed + 200 random + 50 random-pattern grammars, seed 0.
[Full default report](default.md), [checker result](default.txt). The wrapper's
subsequent extra-fixture glob initially included macOS AppleDouble `._*.y` files;
that is a harness/setup error, not behavioral Red. Excluding metadata resumes
only the real additional fixtures; the completed 318-grammar core run is retained.
The separate Logos seed and shared integration gates are still pending.
