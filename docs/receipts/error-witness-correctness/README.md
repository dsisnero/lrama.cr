# C3 — Real error-state witnesses

C3 repairs the native error report at starting checkpoint `b2dee8c`, following
completed C1/C2 and C2's independent review. Scope: executable first-error
witnesses, explicit proof/unknown boundaries, maintained regression and generated
integration gates. It does not qualify C4-C6 or the whole port.

## Red and implementation

Fresh baseline: `make inventory-preflight` passes; `make lint` passes 259 files;
`make test` passes 1,735 specs. Root `make inventory` reproduces the recorded
shared-store reference failures for absent preserved Command-IO files.
The shared store, stash and vendor submodules are preserved.

`make spec-correctness-c3` reproduces [three examples with two contract failures](red.txt):
a reported input fails in another state, and a longer reachable witness is lost
behind a shadowed shortest derivation. The acceptance/helper control passes.
The original three seed assertions are preserved in
[`spec/error_witnesses_spec.cr`](../../../spec/error_witnesses_spec.cr), which is
now part of normal `make test` / frontend gates. The old opt-in path forwards to
that maintained suite.

The graph/shortest-nonterminal approximation is removed. The report executes
prefixes through a side-effect-free subclass of the production runtime with
real packed tables. It searches full state stacks at lexer request boundaries
in breadth-first terminal-number order. Every emitted witness has actually
failed in its named state without an implicit EOF. Keeping only the first path
to an identical request stack preserves future reachability in this static
model, including longer derivations that reach different stacks. This is
configuration exploration, not filtering graph candidates.

[The model and proof](../../error-witnesses.md) define first exposed errors,
LAC/on-error-reduction behavior, diagnostic expected-token unions, read costs,
EOF and tie policy. Complete/minimal results require actual configuration
closure without dropped work. Budget hits, nonterminating reduction/LAC paths
and requests after EOF explicitly report incomplete/unknown; absent witnesses
never prove unreachability in an incomplete search. Recursive grammars may
remain incomplete. The new runtime LAC-step hook is empty for ordinary parsers
and only bounds report analysis.

## Qualification and integration

[Green](green.txt): 25 maintained specs pass. These include all three seeds,
eight fixtures under LAC off/on, deterministic ties and finite closure, each
search budget, recursive stacks, alias read cost and bounded nonterminating
intentional reduction/LAC cycles.

Independent bounded enumeration explores token strings through a separate
real-runtime oracle without configuration pruning or calls to the report's
Probe. Up to four non-EOF tokens plus implicit EOF are enumerated for shadowed
and longer reduce/reduce paths, nullable and cyclic rules, recursive stacks,
nonassoc errors, resolved shift/reduce conflicts and error reductions. Every
reported witness is replayed; discovered state/token pairs and shortest read
costs agree within the enumeration scope. Alias lengths do not affect read
cost. Exhausted finite request graphs, rather than this bounded enumeration,
supply the broader completeness/minimality argument.

[Generated execution](generated.txt): **40 configurations, 1,060 witnesses,
80 accepted-input controls**. Both grammar frontends and `.y`/`.crg` formats,
LALR/IELR/PSLR, supported LAC modes and intentional fallbacks are exercised by
actual CLI `--report=errors` and `--report=list-errors`. Every advertised input
is replayed in a compiled generated parser, checking failure state, exact read
cost, unexpected token and the union of runtime diagnostic expectations. Two
accepted inputs run in each configuration. Recovery is disabled to observe the
first exposed error; arbitrary actions, predicates and scanner realizability
remain outside the declared syntactic contract.

`make spec-error-witnesses-runtime` is required by `make spec-crg`; C1's matrix
and C2's full matrix remain attached. All Crystal builds run sequentially with
repository `.crystal-cache` and `TMPDIR` below `temp/`.

## Gates, parity and next work

[Final gate receipts](gates.json) and [output summaries](gates.txt) record the
normal, frontend and generated-runtime checks. Root
inventory remains the known shared-store limitation; the documented fresh-clone
workflow [passes 1,982 rows with 17 known provider warnings](inventory.txt)
in the committed branch with independent real SQLite storage. The [input hashes](inputs.json)
identify the unchanged implementation and contracts tested before this receipt-only amendment.
No ledger mutation is appropriate: this is a native report extension, there are
no existing exported references to `reporter/errors`, and no new Ruby parity
claim is made. Counts remain 1,982 rows (244 ported / 1,449 partial / 248
intentional divergences / 41 skipped), with 17 known source-provider warnings.
The upstream pin stays `ruby/lrama v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

Next is C4's regex-literal preservation contract, starting with
`make spec-correctness-c4` and its packet. C4 implementation and convenience
features are outside this phase. The [canonical queue](../../../plans/parity.md#where-we-are)
records C3's completed gates and the concrete C4 starting task.
