# Generator correctness qualification — active

User priority: correctness before Crystal ease-of-use additions. Reviewed branch:
`feat/crystal-idiomatic-generator` at `2955fdc` (implementation `5667cec`).
Vendor/parity baseline: `main` at `c4155c4`, Ruby lrama
`v0.8.0-193-g6e5d75d9` (`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).
Do not alter the reference submodules or preserved stash during these repairs.

## Where we are and ordered next work

For a smaller model/context, read [the executable handoff](handoff/generator/START_HERE.md)
and only its active phase packet. Prepared opt-in Red contracts do not fix or close
the remaining phases. Default gates intentionally do not execute those open seeds.

The existing 251-file lint gate and 1,731 specs pass at the review baseline.
Additional probes reproduced four acceptance-blocking defects. C1-C4 are
closed below; the C5 conformance gaps remain open. Implementation
history alone does not close a finding.

1. **C1 — complete:** ordinary LALR/IELR tokenization is restored; Red/Green,
   generated execution, sequential gates and scoped parity evidence are recorded.
2. **C2 — complete:** intentional error reductions run before LAC rejection and
   LAC rechecks the reduced stack; 100 generated configurations, pure-LAC controls,
   expanded interactions and iCalendar specs pass in normal gates.
3. **C3 — complete:** replayed configuration search, explicit unknown limits, 25 maintained specs and 40 generated configurations pass.
4. **C4 — complete:** shared native lexical protection, 49 maintained specs and eight generated configurations preserve literals and real references.
5. **C5 — next:** finish the pinned upstream PSLR conformance matrix and record
   intentional divergences. Full scanner-FSA compatibility remains unqualified.
6. **C6 — queued:** qualify compatibility and performance before considering
   additional APIs. Ease-of-use roadmap items remain deferred.

The remaining opt-in contracts under `spec/deferred/generator_correctness/` are
maintained, runnable seeds. C2 fixtures are promoted under
`spec/fixtures/error_reduction_correctness/` and run through `make spec-crg`.
Scratch probes are not needed to resume. Promote repaired seeds to the default
suite/integration gates before closing their phase.

## C1 — LALR/IELR token profiles (P1; complete)

**Finding at review baseline:** `TableBuilder#compute_state_token_profiles` used
only shift tokens outside PSLR, while every generated parser enabled
`state_profile_for`. A valid
lookahead needed for a reduction can be excluded, and a shorter token wins.

Minimal grammar (token patterns `A="a"`, `GT=">"`, `SHR=">>"`):

```text
start: A GT | x SHR;
x: A;
```

**Observed before repair:** `a>` succeeds everywhere. For `a>>`, the default generated LALR
lexer returns status 1/nil, ordinary longest-match tokenization returns status
0/`"shift"`, and the Logos generated lexer also returns status 0/`"shift"`.

**Red:** add this exact case to maintained `.y` and `.crg` generated-execution
fixtures for LALR and IELR, retaining plain/custom-lexer and Logos controls.
Assert full status/result/token observations, not only token-profile contents.

**Implementation decision:** establish and preserve ordinary LALR/IELR lexical
semantics before choosing a fix. Contextual lexing must be explicit or profiles
must account for every valid action, including reduction/default lookaheads.
Do not fix only the named fixture or remove PSLR's intended contextual behavior.

**Integration/exit:** execute both grammar frontends and generated lexer backends;
check ambiguous-length/identity tokens, reductions, default reductions, layouts,
existing parser-profile/PSLR cases and custom lexers. The accepted inputs/results
must agree at the documented mode boundary. Run the phase gates below, record
Red/Green evidence and compatibility decisions, then commit/sync before C2.

### C1 implementation and evidence

Automatic `state_profile_for` selection is now PSLR-only. Ordinary LALR/IELR
parsers call `next_token`, preserving maximal munch, declaration-order identity
priority and reduction lookahead behavior. Public shift-profile metadata and
explicit caller-directed profile scans remain available unchanged; comments and
API documentation distinguish metadata from a valid automatic lexical filter.

The regression fixture includes reduction lookaheads (`a>>`), incorrectly
accepted contextual inputs (`<>>`, `if;`), extra input, ordinary identifiers,
default reductions and whitespace. Four Red mode/format configurations become
sixteen passing frontend/generated-backend configurations, with 256 complete
native observations. Two pinned-source C programs independently pass sixteen
status/result controls with an explicit maximal-munch scanner. Assertions are
unchanged between Red and Green. [Receipts](receipts/token-profile-correctness/README.md).

The existing contextual-lookahead integration fixture explicitly selects PSLR;
its assertions are retained. iCalendar's overlapping TEXT/IDENT patterns also
required contextual lexing, so its grammar now explicitly selects PSLR and
declares ten lexical precedence pairs. Its seven typed AST/location/hook/recovery/
repair specs pass unchanged. Both committed example parsers are regenerated;
iCalendar retains the documented default-generated-lexer contextual boundary,
not a new claim of PSLR/Logos equivalence. No convenience API is added.

The two source Output/Command rows remain partial, with C1 evidence and references
updated through real Porting in a separate bootstrapped branch store. No ported
status is assigned and all 1,982 row counts stay unchanged. The pre-existing shared
store references stashed main files and is left intact; inventory gates use the
isolated branch snapshot rather than suppressing its reference errors.

C1 qualification (2026-12-26): `make lint test spec-crg spec-logos` passes
(252 inspected files / 1,731 default and 1,731 Logos specs). Generated lexer/type,
parameterized and CLI lifecycle execution gates also pass; both regenerated
examples retain their existing native specs. The isolated branch inventory passes
1,982 rows with the known 17 provider warnings; typed reconciliation is partial
at its documented source-only boundary. Source Output/Command rows stay partial
at isolated revisions 1/2; row status counts and vendor pins are unchanged.

## C2 — LAC and error reductions (P1; complete)

**Finding:** `ParserCore#parse` calls `lac_accepts?` before applying the on-error
reduction. Rejecting the lookahead here prevents the reduction from establishing
the recovery state; skipping LAC only after recovery begins does not solve it.

**Source/reproducer:** the maintained `on_error_reduce` example in
`spec/integration/crg_frontend.sh`: `start: x B | x error C | A B; x: A`,
`on_error_reduce x`, tokens `a/b/c/x` and whitespace skipping, recovery enabled.
Input `a x c` returns status 0/result `"c"`/one diagnostic. Adding
`--define=parse.lac=full` returns status 1/nil/two diagnostics.

**Red:** run `make spec-correctness-c2`; LAC-enabled variants, traces and passing
non-LAC/directive-free controls are prepared. Preserve their assertions. Cover `.y` and `.crg`, explicit LALR/IELR LAC and default PSLR LAC.
Assert recovery status/result, diagnostics, reduction and hook order, and input
consumption. Define the expected interaction from the intended error-reduction
contract; do not disable LAC globally or discard its expected-token guarantees.

**Integration/exit:** preserve no-directive behavior, normal LAC early-error
checks, predicate failures, inserted/removed repair tokens and recovery hooks.
Run phase gates and generated recovery cases on both lexer backends, document
any experimental boundary and commit/sync before C3.

### C2 implementation and evidence

`TableBuilder` now exposes per-state intentional `on_error_reduce` rule numbers
independently of packed `yydefact`; generated parsers forward them through
`ParserCore#on_error_reduce_rule`. On a lookahead with no explicit table action,
LAC recognizes that the fallback default is intentional, lets the reduction
establish recovery context before error reporting, then rechecks LAC on the
resulting stack. Ordinary defaults, explicit actions, directive-free controls and
exploratory parsing still keep their canonical LAC semantics and callbacks.

The promoted regression runner (`scripts/audit/error_reduction_correctness.py`)
covers 80 seed configurations across both grammar formats, both grammar-build
frontends, both generated backends, LALR/IELR LAC off/on, PSLR full LAC and
directive on/off. Twenty additional generated configurations cover typed user
values, common/parse/lex params, all recovery hooks, predicate failures, token
deletion, typed repair insertion and action/input ordering. The assertions retain
delivered-token, diagnostic, result and trace snapshots; pure-LAC controls and
the seven iCalendar specs remain unchanged. Fast and full targets pass, C1's
token-profile matrix remains required by `spec-crg`, and the full runner is wired
into normal `spec-crg` execution. [Receipts](receipts/error-reduction-correctness/README.md).

## C3 — Reachable error-state witnesses (P2)

**Finding:** `Reporter::Errors#shortest_paths` expands nonterminal graph edges
using shortest derivations without checking whether the resolved LR parser can
perform those reductions. Graph reachability is not an executable error witness.

Reproducer (`--report=errors,states`):

```yacc
%token A X Y BAD
%%
start: a X | b X Y;
a: A;
b: A;
```

**Observed:** the report claims `A X EOF` reaches error state 7; the generated
parser accepts it with status 0. `A EOF` is listed for states 3 and 4 but actually
fails in state 1. Reduce/reduce resolution makes the claimed `b` path unreachable.
State IDs here identify this review baseline and must not become the algorithm.

**Red:** replay every emitted witness in the resolved table interpreter/runtime,
asserting failure and its claimed state. Include this conflict case plus
conflict-free grammars, nullable/cyclic derivations, nonassoc errors and
`on_error_reduce`. Verify shortestness where advertised with an independent
bounded enumeration on small fixtures; a witness alone does not prove minimality.

**Complete:** breadth-first exploration executes the real runtime on full stacks
at lexer request boundaries; every emitted witness is validated. Finite closure
proves completeness and least read cost in the declared syntactic model;
budget-limited results explicitly retain unknown states and unproved minimality.
[Model and proof scope](error-witnesses.md). All 25 promoted specs, independent
bounded enumeration, 40 generated configurations / 1,060 witnesses, normal phase
gates and isolated SQLite inventory pass. [Receipts](receipts/error-witness-correctness/README.md).
C4 is next; no convenience work or whole-port completion claim is included.

## C4 — Regex-safe action rewriting (P2)

**Finding:** `Crg::Lowerer#rewrite_location_chars` protects several Crystal lexical
forms but interprets `@` inside regex literals as a bound location reference.

Minimal `.crg` rule with `token A : String = "@x"` and no `locations`:

```crystal
rule start : Bool
  | x: A => /@x/.matches?(x)
end
```

**Observed:** generation fails with `@x requires locations`; valid regex contents
must not require source locations or be rewritten as stack accesses.

**Red:** generate, compile and execute the case with locations off/on. Cover
escaped delimiters, regex character classes/interpolation, division expressions,
strings, comments, heredocs and real `@binding`/`@span` references together.
Do not mistake every slash for a regex delimiter or suppress real reference checks.

**Integration/exit:** use a shared, explicit Crystal lexical contract for action
rewriting; audit adjacent value-reference/converter scanners for the same issue.
Preserve exact literal contents, values and spans. Run generated action/typed
value/inline/parameterized fixtures and phase gates; commit/sync before C5.

**Complete:** native code capture, location/value references and indentation now
share a lexical contract. Literal payload, UTF-8/CRLF and live interpolation are
qualified by 49 maintained specs and eight compiled configurations with 37
Boolean contracts each. Inline/parameterized copies retain native mode/context;
source-compatible scanning stays the default. Unsupported/ambiguous forms have
explicit native boundaries. [Model](native-code-literals.md),
[Red/Green and gates](receipts/native-code-literals/README.md). C5 is next.

## C5/C6 — Conformance and qualification

[The pinned vendor/paper verification](pslr-verification.md) separates full-paper
semantics from the current vendor's intentionally no-LAC subset. Keep full LAC
requirements for our paper-conformance target; do not silently copy the vendor's
ERR-05/06/07 exclusions. Earlier vendor variants have different LAC policies.

Two intake gaps are reproduced: native PSLR accepts nullable `/a*/` token patterns,
and native `.y` does not implement upstream `%token-pattern` syntax. The first C5
Red should expose LEX-02 through the independent oracle's external native adapter;
track unsupported syntax separately. Require explicit pass/fail/unknown/excluded
results for all 61 requirements before claiming conformance.


Before claiming PSLR complete, pin the exact upstream experimental revision and
map its fixture families to maintained source/native executable observations.
Finish remaining layout/EOF token-action, precedence/tie, complete-conflict,
fallback-profile and scanner-prefix compatibility cases. Keep known partial
algorithmic coverage explicit; papers and a passing subset are not conformance.

Then establish ordinary `.y` compatibility against `main` and a complete feature
interaction matrix (LR mode × frontend × generated backend × LAC/recovery × typed
actions/layout/lexer states at supported combinations). Unsupported combinations
must be explicit rather than silently produce different accepted languages.

Benchmark only after correctness passes: compare to `main`, record grammar and
input sizes, generation/runtime allocations and time, source/table sizes, and
results/checksums. Include overlapping-token and malformed/recovery workloads;
do not trade accepted language, action order or diagnostics for speed.

## Phase gates, evidence and progression

- Run sequentially: focused Red before behavior edits, focused Green, then
  `make lint`, `make test`, `make spec-crg`, `make spec-logos`, and
  `bash spec/integration/crystal_generator_features.sh`.
- Run relevant existing CLI/report, parameterized and generated-runtime checks
  for the changed phase; preserve their assertions and source controls.
- Check inventory/preflight against the pinned vendor ledger when applicable;
  explain native-only extension boundaries. Never infer Ruby parity from native
  structural discovery or mark rows ported without real verification/completion.
- Record commands, complete results, failures and intentional boundaries in the
  phase evidence; refresh the branch resume block and concrete ordered next task.
- Review the scoped diff and commit tests, implementation, evidence and plan
  together. Pull/rebase, push and verify clean synchronization before advancing.
- A phase is not closed by Green alone. Convenience/ASDL/visitor/API expansion
  stays deferred until the correctness/conformance acceptance criteria above pass.

This initial update is documentation only: validate links, recorded probe facts
and the scoped diff; do not manufacture behavioral Red evidence for a plan edit.
