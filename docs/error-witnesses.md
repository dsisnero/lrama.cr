# Error-state witness model

`--report=errors` (alias `--report=list-errors`) reports token sequences that
expose the **first syntax error** in the named state. It is opt-in and remains
excluded from `--report=all`. `Reporter::Errors#analyze` returns the same entries
with completeness, reasons, unreported states, configuration count and LAC mode.
`entries` is a convenience projection; consult the analysis before interpreting
missing entries. `Entry#shortest?` is false for every incomplete analysis.

## Static contract

The model executes the actual native runtime on the resolved, packed tables.
Conflict decisions, default reductions, goto actions and intentional
`on_error_reduce` fallbacks are the ones used by generated parsers. Recovery is
disabled so the callback captures the first exposed error before any repair,
error-token shift or stack popping. Semantic values are nil, predicates are assumed successful without execution,
and actions/lifecycle user code do not execute. This is a
syntactic token model: it does not prove that a contextual scanner can emit a
sequence, that a predicate succeeds, or that arbitrary user code terminates.

LAC follows the generator's policy: `parse.lac=full/1/true/yes/on` enables it
(case-insensitive); PSLR always enables it. With LAC, canonical invalid lookahead
can expose an earlier stack than ordinary dispatch. Intentional error reductions
establish their context before LAC rechecks, preserving C2 semantics. Without
LAC, packed ordinary defaults can postpone the error until after reductions.

Each unexpected token has its own replayed witness. `expected` is the union of
the runtime diagnostic expectations at the stacks of the emitted witnesses;
it is not a grammar FIRST set or a promise about every stack with that state ID.
It preserves the runtime's non-LAC diagnostic policy (including its exclusion of
EOF) and LAC's stack-sensitive canonical expectations. A union can overlap the
unexpected set when distinct stacks expose the same state. EOF in an input is
an explicit lexer read, displayed as `end of file`.

## Search, cost and proof scope

The search starts with empty input. When the runtime requests a token beyond
the supplied prefix, it suspends by raising an internal exception and records
the **entire state stack** at that request. The search extends prefixes in
breadth-first order over terminal numbers, excluding the reserved error and
undefined tokens. Each trial starts a fresh parse and either accepts, exposes
an error, requests another token or reaches the reduction/LAC step budget.
Every emitted sequence has therefore already failed in the actual runtime,
with no implicit EOF inserted and with the advertised number of reads.

The cost is lexer reads, **including EOF as one read**, not bytes, display-name
length or reductions. Keep the first witness per `(state, unexpected token)`;
for equal costs choose terminal-number lexicographic order. This does not attempt
to list every equally short sequence. Sort entries by state ID.

At a lexer request in this model there is no pending lookahead, all values are
nil and all user effects are disabled. The current control state is the stack
top. Two equal full stacks have identical possible futures; the first prefix
has the least cost and wins the tie order. Discarding subsequent prefixes with
that same stack thus preserves reachability and shortest cost. Nonterminal graph
edges and shortest grammar derivations are never used to infer executions.

If the queue exhausts without dropping work, all reachable request configurations
have been expanded on every permitted terminal. Each execution either ends or
reaches an already expanded configuration. This establishes completeness for
first errors in this static model and least read cost for each emitted pair,
beyond the independent small-fixture enumeration. It also proves that other
states cannot expose a first error in this model, even if those LR states are
reachable during successful parses. A finite queue can exhaust for a grammar
with infinitely many accepted strings when those strings revisit request stacks.

## Explicit incomplete results

Default limits are 4,096 distinct request configurations, 32 token reads and
10,000 combined reduction/LAC steps **per replay**. The constructor accepts
smaller/larger limits for analysis. If any work is dropped, the result is
**incomplete**, every emitted entry has unproved minimality, and states without
witnesses remain **unknown**. The text report prints both the limits and the
reason(s), even when no witnesses have been found. It never calls a bounded
prefix enumeration exhaustive. A request for input after EOF also produces an
explicit incomplete result rather than extending the token language past EOF.

Recursive stacks can produce infinitely many configurations; intentional
reduction cycles can prevent a replay from reaching its next request. Both are
bounded without a false unreachability/minimality claim. Step counting includes
LAC's diagnostic simulations as well as real reductions; the runtime's default
LAC step hook is empty, so ordinary parser behavior is unchanged. This analysis
is not a decision procedure for every pushdown parser. It offers proven
witnesses with complete/minimal results only when configuration closure actually
finishes, and explicit unknown results otherwise.

## Maintained acceptance

`make spec-error-witnesses` (also `make spec-correctness-c3`) runs the promoted
seeds, independent bounded token-string enumeration, limits and liveness tests.
`make spec-error-witnesses-runtime`, required by `make spec-crg`, generates actual
CLI reports and compiles/replays every witness in generated parsers for both
frontends and formats, LALR/IELR/PSLR, LAC and error-reduction settings. Accepted
controls guard against a replay oracle which treats every input as an error.
