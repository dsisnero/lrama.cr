# C5 native PSLR qualification — active, incomplete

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
parser. Missing canonical support currently exits 3; it must not become a pass.

First reduced counterexamples, recorded before their repair:

- Dot consumes byte 10; the oracle's `lex-bytes` reduces to `.` with newline.
- `lex-dialect` reduces to `\w` with `a`; escapes `\d`, `\s`, hexadecimal and
  high-byte ranges are included as explicit byte-domain controls.
- `lex-no-pattern` reduces to `%token A` / `s: A` without a scanner declaration.

Run these opt-in regressions directly with:

```
crystal spec spec/deferred/generator_correctness/c5_byte_regex.cr
```

The full fixed-family adapter run and remaining C5 acceptance are pending.
No native requirement row is certified by these partial observations.
