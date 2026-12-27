# Native PSLR core conformance

C5 targets the 61 core requirements of the independently verified
[`ydah/lrama` oracle at `5155ce7`](pslr-verification.md). Its executable checks
compare native generation, tables, scanner choices and compiled parser events.
The ordinary `lrama/` and `racc/` reference pins are unchanged. This is a native
extension qualification, not a new Ruby ledger completion claim.

## Reproduce

The normal specs include the repaired nullable-pattern seeds, byte-regex
contracts, finalized ties and scanner compatibility controls:

```sh
export TMPDIR="$PWD/temp/c5-tmp"
export CRYSTAL_CACHE_DIR="$PWD/.crystal-cache"
mkdir -p "$TMPDIR"
make spec-correctness-c5
make spec-pslr-runtime
```

The generated-runtime target replays frozen independent expected events from
`spec/fixtures/pslr_conformance/runtime.json`. It compiles parsers sequentially
with both grammar frontends, in merged and canonical modes. `make spec-crg`
includes this target. The normal runtime replay needs no external oracle checkout.

For complete external qualification, provision an isolated checkout without
touching the reference submodule:

```sh
git clone https://github.com/ydah/lrama.git temp/c5-oracle
git -C temp/c5-oracle checkout --detach 5155ce7aecf3b7e16d91e79e7e4f81cb8382439c
make spec-pslr-conformance
python3 scripts/audit/pslr_conformance/run.py --frontend logos --random 20 --patterns 10 --seed 1000
```

`PSLR_ORACLE` selects an existing checkout. The wrapper verifies its exact HEAD
and clean tracked files, runs the pinned selftest, builds the native adapter, then
executes all 68 fixed grammars and the requested deterministic random grammars.
The default run adds 200 random grammars and 50 random-pattern grammars, from
seed 0. LAC stays enabled; there are no exclusions. Any unknown requirement or
additional difference fails the target. Logs, generated artifacts and the full
61-row report remain under `temp/pslr-conformance-<frontend>-<seed>/`.

## Observed native implementation

The adapter translates the oracle's JSON grammar to native syntax, lowers it
through the real `.y` and `.crg` frontends, and uses `States`, `TableBuilder`,
`LexerBuilder` and the Crystal generator. The parser observations come from the
compiled generated parser. Trace wrappers observe committed token/layout events,
assign the protocol's token ordinal values, and record actual rule actions and
error callbacks. They contain no alternate scanner, parser or reference model.
Tables and diagnostics are projections of native data, not expected values.

The static model uses grammar LR items and lookaheads, parser precedence after
conflict resolution, and the shared byte-regex AST. Nullable scanner rules and
rule terminals without patterns are rejected in PSLR with grammar diagnostics.
Nullable patterns retain their existing LALR/IELR compatibility boundary.

Lexical identity and length precedence are separate, non-transitive relations.
At every scanner prefix, complete resolution compares a proposed current match
against every current token and every token that matched an earlier prefix.
A unique winning shorter match keeps its own end position. An unresolved prefix
clears the best match, while retaining the set of earlier matching tokens.
Fallback uses the native precedence decisions, then longest match and declaration
order at the dissertation's unspecified pairs. Already selected layout is
committed before fallback; its text reaches the next token, including EOF.

Ties contribute cross pairs before transitive closure. Set operands contribute
only conflicting pairs; direct token pairs can tie without a scanner conflict.
Specificity orders token/token, token/set, set/set, then all/all. No-tie decisions
are symmetric, not transitive. Only stronger tie paths can override a weaker
no-tie; a remaining no-tie contradicted by closure is rejected.

State splitting retains the native annotations as lookahead relevance filters,
including tokens which acquire rivals through ties. `PslrStateCompatibility`
snapshots the LR(0) graph and follows pairs of LR(1) kernel contexts along every
shift/goto path. Closure is shared with the canonical backend. At each state, native parser conflict resolution produces the acceptable
tokens and the full scanner comparison below checks them. The static condition
also preserves distinct profiles in pure-reduction states; runtime token-request
timing is checked separately. Different paths to
one origin stay separate contexts; they are not unioned by origin ID. The visited
key contains the LR(0) state and both complete kernel-lookahead signatures.

`PslrScannerCompatibility` compares supplied profiles over the full scanner FSA,
rather than selecting a few pair witnesses. Its visited key contains the scanner
state, the two sets of earlier matching tokens, the two selected tokens and
whether their selected end positions agree. Every input prefix is represented,
including loops. Both finite products are exhausted without a path-length or
input-length bound. A side with no match is irrelevant; two unresolved sides
agree; otherwise both token and end position must agree. Finalized ties and
layouts are included before comparison.

Independent table checks compare actual native states with canonical LR(1)
along shifts/gotos and scanner-prefix products for each executed grammar. This
does not constitute a universal proof of the complete generator or every native
API. Runtime enumeration has explicit corpus/input limits; those limits do not
establish global unreachability, global minimality or universal generator
correctness. The receipts qualify the executed core catalog and deterministic
seeds, not every dissertation extension or grammar.

`--define=pslr.canonical=true` disables merging while retaining `lr.type=pslr`.
It constructs real LR(1) kernels keyed by their complete lookahead sets, then uses
the same native conflict resolver, scanner and generated runtime. The library
entry point is `States#compute_canonical_pslr`. This is not a Bison comparison.

PSLR retains the LR(0) token-request timing even when precedence removes every
shift. Packing keeps an explicit action in such a state while retaining its
fallback reduction. LAC checks the lookahead before real reductions and runs no
semantic action. A reduction whose known lookaheads are exhausted by precedence
stays empty; an explicitly empty canonical epsilon snapshot also stays empty.
Neither falls back to LALR goto-follow caches. Existing no-LAC and intentional `on_error_reduce` contracts
remain covered by their maintained controls.

## Syntax and reporting boundaries

| Oracle notation | Native mapping / boundary |
| --- | --- |
| `%token-pattern` | `.crg` token patterns / native `.y` `%lexer`; the upstream directive is not accepted as native `.y` syntax |
| `{TOKEN}` pattern references | Grouped expansion preserving the referenced byte language; native `.crg` also has fragments |
| `%symbol-set`, `%lex-prec`, `%lex-tie`, `%lex-no-tie` | Native `.crg` declarations, with stable mapped token identities |
| Token actions | The protocol's ordinal value is supplied at the actual generated token-return boundary and carried through actual rule actions |
| Byte patterns | Dot excludes newline; NUL and high bytes remain bytes. Native hexadecimal escapes, bounded repeats and uppercase class complements are additional native syntax |
| Canonical switch | Native `pslr.canonical=true`, same PSLR runtime and LAC |
| Useless precedence | Contextual scanner-decision use, distinct from the older pattern-wide native report |

`States#pslr_used_lex_prec_indices` and the existing `PSLR Useless` report retain
their pattern-wide meaning for compatibility. `ScannerAccepts#used_precedence_indices`
and `PSLR Context-Useless` report actual complete decisions in structurally
reachable token-reading states; the external adapter uses this contextual data.
Structural reachability follows selected shifts and gotos after precedence. It
is a conservative graph property, not proof that a token-language path exists.
An old pair inadequacy alone no longer rejects generation: the complete scanner
conflicts are authoritative. Existing pair witness details remain available for
confirmed conflicts.

Unsupported observations must remain unknown. The ordinary provider's no-LAC
exclusions, source C interfaces, scoped lexical declarations, lexical
nonterminals and other extensions are not certified by this core native target.
Current results and Red/Green evidence belong in the
[C5 receipts](receipts/pslr-conformance/README.md).
