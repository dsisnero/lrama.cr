# PSLR authority and verification — 2026-12-26

Correctness is the goal; Crystal conveniences follow qualification. The local
papers are `docs/papers/pslr1-denny-2010.pdf` and `ielr1-scp-2010.pdf` (there is no
`pslr/` PDF directory in this checkout). Their hashes match the reference catalog.

## Which source governs correctness?

1. **Normative semantics:** the PSLR dissertation's definitions and assumptions,
   with the IELR paper for recognition/conflict-resolution guarantees. A paper
   describes the intended algorithm, not proof that an implementation is correct.
2. **Executable evidence:** an independently implemented reference model, tested
   against handwritten cases and mutations, plus differential generated execution.
3. **Implementation comparators:** pinned vendor branches and a specifically
   identified Bison PSLR implementation. Match supported domains and record
   differences; implementation age, name or a green suite does not settle a
   disagreement with the definitions.

The baseline vendor submodule remains `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
The experimental PSLR comparisons below are separate references, not an upstream
baseline migration or a new ledger completion claim.

## Pinned vendor references

| Repository / branch | Inspected revision | LAC policy / evidence |
| --- | --- | --- |
| `ydah/lrama` `pslr_parser` / [PR 774](https://github.com/ruby/lrama/pull/774) | `5155ce7aecf3b7e16d91e79e7e4f81cb8382439c` | Current implementation deliberately omits LAC; code, conformance catalog and execution checked |
| `ruby/lrama` `pslr-without-lac` | `140618892686af4dcf6902d4f6637f5e71806884` | Pinned NEWS explicitly omits LAC; policy inspected, suite not rerun on this variant |
| `ruby/lrama` `pslr-generation-speed` | `53f6f51d4b512dca1a8cea42d6d0f7c062180bc7` | Same documented no-LAC policy; policy inspected, suite not rerun on this variant |
| `ruby/lrama` `perf/pslr-compact-compatibility` | `bbca3e5c52ade84be19df232c1b5ae2a67dd48ec` | Earlier policy exposes `parse.lac`, default full for PSLR; policy inspected |
| `ydah/lrama` `feature/pslr_parser` | `0ccaa227355d1e9a27e8c740172cae1e910dc47e` | Earlier NEWS describes a lightweight PSLR LAC check; policy inspected |

The `rubykaigi-pslr_parser` historical ref `6df3dc919b04d801050d25a85f147cb3a2676097`
was identified but is not used as a behavioral oracle. Moving branch names must
not silently replace these pins. No pinned Bison PSLR checkout/version was present;
no empirical correctness ranking is claimed for an unspecified prototype/fork.

## Paper checks and implications

- **Definition 2.2.12**, printed p. 15 / PDF p. 21: acceptable tokens include shift
  tokens and reduction lookaheads. A shift-only snapshot cannot be an automatic
  lexical filter. C1 keeps ordinary LALR/IELR scanning separate from explicit PSLR.
- **Definition 3.1.1**, section 3.1: pseudo-scanning chooses among matches acceptable
  to the current parser state. This is an explicit lexical semantic choice, not
  an invisible change to an ordinary LALR/IELR scanner.
- **Section 3.2**, including printed p. 28: lexical precedence is not implicitly
  transitive. Distinguish identity, length and autolength decisions. Normal-row
  unresolved complete conflicts must not silently use declaration order;
  fallback/error-row completion is a separate policy.
- **Definitions 3.4.1/3.4.3**, printed pp. 64-65 / PDF pp. 70-71: compatibility
  concerns every relevant input/prefix match selection, with empty-side
  irrelevance. Native pair-witness/per-origin approximations are not a proof of
  this property. Finite scanner-FSA prefix groups can implement the test without
  brute-forcing unbounded input strings.
- **Section 3.5.2**, printed p. 72 / PDF p. 78: exploratory LAC parsing uses a
  temporary stack and runs no user semantic actions, then computes expected tokens
  from the original context. Removing LAC to match the latest vendor would abandon
  these requirements; retain it for the full-paper target and repair C2 explicitly.
- **Section 3.6:** layout participates in scanner profiles and conflict resolution,
  then is consumed rather than passed as a parser terminal. Lexical ties, layout
  and precedence must stay separate concepts. Byte-oriented text/regex behavior is
  an implementation domain and must be stated rather than inferred from a general
  character-alphabet definition.
- **IELR paper abstract and algorithm:** compatibility must preserve canonical LR
  recognition with conflict resolution. State counts, benchmarks and table-size
  improvements are not correctness or equivalence proofs.

## Executed vendor/reference checks

A separate scratch clone at `5155ce7...` was inspected; the repository's pinned
submodule and preserved stash were untouched.

```sh
ruby spec/pslr-conformance/bin/pslr-conformance selftest
ruby spec/pslr-conformance/bin/pslr-conformance check --lrama=. --without-lac --random=0 --report=../vendor-conformance.md
```

Both exit 0. Observed selftest results: 88 clauses / 61 requirements; 55/55
reference-definition cases reached; 134 handwritten inputs agree; two reference
computations agree on 218 grammars / 26,154 inputs; all 90 requirement/mutant
pairs are detected. The vendor check reports **58 pass / 0 fail / 0 unknown /
3 excluded**, plus **50 random grammars / 0 differences** (record the observed
count even though the command requested zero additional random cases).

The excluded requirements are **ERR-05** (no rule action on erroneous lookahead),
**ERR-06** (canonical expected tokens) and **ERR-07** (exploratory parse has no
rule actions). This is a tested vendor subset, not full-paper conformance and
not a passing result for this Crystal generator. The vendor oracle is independent
of its generator, but still needs review; selftest results are evidence, not a
mathematical proof. Logs and pinned revisions accompany C1's receipts.

## Confirmed native gaps to carry into C5

Additional intake probes, not repairs in C1:

- Native `.crg` PSLR generation accepts `token A : String = /a*/` (status 0).
  Vendor `ScannerFSA` rejects nullable patterns, and its LEX-02 requirement checks
  this. A nullable token pattern must not be silently treated as nonempty-only.
- Native `.y` rejects `%token-pattern A /a/` at the directive (status 1). The native
  `%lexer` extension and `.crg` frontend are not wire-compatible implementations
  of all upstream PSLR declarations. Migration mappings are conceptual where
  upstream syntax is not implemented; unsupported syntax must remain explicit.

C5 should first expose native results through the independent oracle's external
adapter protocol, including nullable-pattern rejection. Track every requirement
as pass/fail/unknown/excluded; native full-paper qualification must not copy the
vendor's three LAC exclusions. Record syntax compatibility separately from
algorithm/runtime equivalence. A future Bison PSLR comparison must pin its source
and run the same observable contracts before it can settle any disagreement.

## Decisions and plan

The `.crg` lowering architecture, explicit LR modes, separate lexical precedence
and ties, typed values and preserved `.y` baseline are sound directions. They do
not establish implementation correctness by themselves. Define reserved versus
contextual keyword behavior, byte/Unicode domains, empty-pattern errors and the
LAC/error-reduction action order before adding convenience syntax.

The ordered repairs remain **C1 → C2 → C3 → C4 → C5 → C6**. C2 must distinguish
intentional error reductions from accidental default reductions and retain LAC's
normal guarantees. C5 owns full prefix compatibility, independent conformance
and the native intake gaps above. Optional AST/visitor/ASDL/API expansion remains
deferred. See [the correctness plan](generator-correctness.md).
