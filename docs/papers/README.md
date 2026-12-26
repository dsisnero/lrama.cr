# Reference papers

Local copies of the primary papers grounding the PSLR work in this branch. Keep
citations tied to section/definition numbers from these PDFs rather than relying
on web summaries or the upstream NEWS notes.

## PSLR primary source

- **File:** `pslr1-denny-2010.pdf`
- **Citation:** Joel E. Denny, “PSLR(1): Pseudo-Scannerless Minimal LR(1) for the
  Deterministic Parsing of Composite Languages,” PhD dissertation, Clemson
  University, May 2010. All Dissertations 519.
- **Landing page:** <https://open.clemson.edu/all_dissertations/519>
- **Downloaded from (author mirror):**
  <https://malloy.people.clemson.edu/publications/papers/jdenny/jdenny.pdf>
- **SHA-256:** `da0049ccad7e432e6bd5192d237c5b4221c01806bbe0a50d38e601c44e3c32a9`
- **Size/pages:** 782,339 bytes, 122 pages (PDF 1.4, pdfTeX).

## IELR foundation paper

- **File:** `ielr1-scp-2010.pdf`
- **Citation:** Joel E. Denny and Brian A. Malloy, “The IELR(1) algorithm for
  generating minimal LR(1) parser tables for non-LR(1) grammars with conflict
  resolution,” *Science of Computer Programming* 75(11):943–979, 2010
  (online 2009). DOI: <https://doi.org/10.1016/j.scico.2009.08.001>.
- **Downloaded from (author mirror):**
  <https://malloy.people.clemson.edu/publications/papers/scp09/scp09.pdf>
- **SHA-256:** `fcfe71996e782d0a5c8416c39a5f2432e0a98b4853dead21acc7738d32095183`
- **Size/pages:** 3,442,562 bytes, 37 pages (PDF/A-1b).

These copies are mirrored in the repository for offline grounding of the port.
Check the original repository terms before redistributing them.

## Section map for implemented / planned PSLR behavior

Use these section pointers when implementing or reviewing PSLR work:

- **§3.1, Definition 3.1.1 (pseudo-scanner):** a pseudo-scanner selects from
  `M(ξ, acc(sp))` for the current parser state `sp`; §3.1 uses the `>` vs `>>`
  template example (§Figures 2.3–2.4) as the motivating length conflict.
- **§3.2.1–3.2.3, Definitions 3.2.1/3.2.3/3.2.4 (lexical precedence):**
  - `%lex-prec` operands are token pairs; the first operator character resolves
    identity conflicts, the second length conflicts.
  - `<~` = `<-` ∧ `-~`; `<<` = `<-` ∧ `-<`; `<s` = `<-` ∧ `-s`.
  - `<-`/`-<` are directional (“right token wins”); `-~` (longest) and `-s`
    (shortest) are symmetric in operand order.
  - Unresolved complete pseudo-scanner conflicts are generator diagnostics, not
    silently resolved by token declaration order.
  - `%lex-prec` rules unused by any complete pseudo-scanner conflict are
    reported as useless.
- **§3.2.4–3.2.8:** ambiguity/self-consistency checks, pseudo-scanner tables,
  conflict resolver, and reporting. Relevant to the remaining
  `lex_no_tie`/scanner-conflict-report work.
- **§3.3 (lexical ties):** tied tokens expand `acc(sp)` so keywords/identifiers
  or related operators are always considered together; layout tokens are also
  added to every `acc(sp)` (§3.6). Tie closure can create pseudo-scanner
  conflicts that `%lex-prec` must resolve.
- **§3.4.3, Definition 3.4.1 and simplified Definition 3.4.3 (PSLR IELR
  extension):** two states are compatible iff, for every input `ξ`, either one
  state has no matching acceptable token (`M(ξ, acc(sp)) = ∅`) or both states
  and their merge select the same highest-precedence match `∆(...)`.
  Theorem 3.4.2 shows the lexical precedence function is merge-stable, which is
  why compatibility can compare the two states without evaluating the merged
  state. This is the authority for the next “full pseudo-scanner path
  compatibility” phase; the current port’s lexical annotations are a scoped
  same-state approximation.
- **§3.5.1 (error fallback):** when `M(ξ, acc(sp)) = ∅`, the pseudo-scanner
  tries the fallback row over all token patterns `T0`, using longest match for
  conflicts unresolved by explicit `%lex-prec`; if that also fails, it returns a
  one-character token. Layout tokens are skipped and scanning restarts.
- **§3.5.2 (LAC):** parser-side lookahead correction addresses delayed syntax
  error detection and incorrect expected-token lists caused by state merging,
  default reductions, and explicit error actions.
- **§3.6 (whitespace/comments/layout):** token names equal to or starting with
  `YYLAYOUT` are layout tokens, added to every parser state’s `acc(sp)` and
  discarded by the pseudo-scanner; layout conflicts with regular tokens still
  require explicit lexical precedence.

## Related upstream implementation notes

The experimental Lrama `pslr_parser` branch and PR
<https://github.com/ruby/lrama/pull/774> are implementation/specification
evidence for the `%token-pattern`/`YYLAYOUT` syntax and scanner tables, not a
substitute for the definitions above. The branch NEWS snapshot was used for
directive and report naming (`%lex-prec`, `%lex-tie`, `%lex-no-tie`,
`--report=pslr`, LAC); the dissertation remains the semantic authority.

## Verified implementation policies

[The pinned branch/paper review](../pslr-verification.md) records the 2026-12-26
comparison. Current PR 774 deliberately omits LAC and excludes three corresponding
conformance requirements; earlier vendor branches enabled it. The dissertation
remains our semantic target, so vendor subset success does not certify full-paper
or native-generator conformance. Keep those targets separate when resuming C2/C5.
