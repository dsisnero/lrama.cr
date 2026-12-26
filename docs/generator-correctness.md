# Generator correctness qualification — active

User priority: correctness before Crystal ease-of-use additions. Reviewed branch:
`feat/crystal-idiomatic-generator` at `2955fdc` (implementation `5667cec`).
Vendor/parity baseline: `main` at `c4155c4`, Ruby lrama
`v0.8.0-193-g6e5d75d9` (`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).
Do not alter the reference submodules or preserved stash during these repairs.

## Where we are and ordered next work

The existing 251-file lint gate and 1,731 specs pass at the review baseline.
Additional probes reproduce four correctness defects. All four are acceptance
blockers; implementation-history entries do not close these findings.

1. **C1 — active next:** preserve LALR/IELR lexical behavior. First add the
   `A GT | x SHR; x: A` generation/execution regression below and confirm Red.
2. **C2 — queued:** retain `on_error_reduce` recovery with LAC enabled.
3. **C3 — queued:** generate error-state witnesses that replay to their claimed state.
4. **C4 — queued:** preserve regex literals when rewriting Crystal action references.
5. **C5 — queued:** finish the pinned upstream PSLR conformance matrix and record
   intentional divergences. Full scanner-FSA compatibility remains unqualified.
6. **C6 — queued:** qualify compatibility and performance before considering
   additional APIs. Ease-of-use roadmap items remain deferred.

Review scratch probes are under `temp/branch-review/`; this document records the
contracts independently because scratch data is ignored. Promote reproductions
to maintained tests/fixtures before changing production behavior.

## C1 — LALR/IELR token profiles (P1)

**Finding:** `TableBuilder#compute_state_token_profiles` uses only shift tokens
outside PSLR, while every generated parser enables `state_profile_for`. A valid
lookahead needed for a reduction can be excluded, and a shorter token wins.

Minimal grammar (token patterns `A="a"`, `GT=">"`, `SHR=">>"`):

```text
start: A GT | x SHR;
x: A;
```

**Observed:** `a>` succeeds everywhere. For `a>>`, the default generated LALR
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

## C2 — LAC and error reductions (P1)

**Finding:** `ParserCore#parse` calls `lac_accepts?` before applying the on-error
reduction. Rejecting the lookahead here prevents the reduction from establishing
the recovery state; skipping LAC only after recovery begins does not solve it.

**Source/reproducer:** the maintained `on_error_reduce` example in
`spec/integration/crg_frontend.sh`: `start: x B | x error C | A B; x: A`,
`on_error_reduce x`, tokens `a/b/c/x` and whitespace skipping, recovery enabled.
Input `a x c` returns status 0/result `"c"`/one diagnostic. Adding
`--define=parse.lac=full` returns status 1/nil/two diagnostics.

**Red:** preserve the existing successful recovery assertion and add LAC-enabled
variants. Cover `.y` and `.crg`, explicit LALR/IELR LAC and default PSLR LAC.
Assert recovery status/result, diagnostics, reduction and hook order, and input
consumption. Define the expected interaction from the intended error-reduction
contract; do not disable LAC globally or discard its expected-token guarantees.

**Integration/exit:** preserve no-directive behavior, normal LAC early-error
checks, predicate failures, inserted/removed repair tokens and recovery hooks.
Run phase gates and generated recovery cases on both lexer backends, document
any experimental boundary and commit/sync before C3.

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

**Integration/exit:** compute paths with real parser configurations/lookaheads or
validate candidates with a complete reachability strategy. Do not merely filter
false witnesses and silently omit reachable states or rename them as correct.
Define/report proven completeness and shortestness limits. Compare reports with
actual runtime behavior, then phase gates, evidence and commit/sync before C4.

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

## C5/C6 — Conformance and qualification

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
