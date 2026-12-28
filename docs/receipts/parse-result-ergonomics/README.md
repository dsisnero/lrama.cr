# E1: parse-result ergonomics

User authorized ergonomics after C1-C6 synchronization at `1372310`. This native
Crystal addition does not promote any Ruby parity status or alter vendor pins.

## Red and implementation

Baseline preflight/lint/default specs pass (280 files, 1,919 specs). Root inventory
retains the preserved shared-store/export mismatch. [Baseline](baseline.json).
`crystal spec spec/runtime_parser_spec.cr` records 23 examples with exactly three
assertion failures for the missing API, zero errors: [Red](red.txt). Those explicit
availability guards were removed after implementation; behavioral assertions remain.

`ParserCore#parse_result(lexer)` runs existing `parse` once and captures its status,
its dynamically narrowed `result`, diagnostics and source in `ParseResult(V)`.
No parse engine, table, lexer, naming, action translation or recovery changes occur.
`accepted?` uses the existing status; `success?` additionally excludes Error/Bug
diagnostics. Warnings do not reject acceptance; valid nil/false are independent
of status. Results retain semantic object identity and source String references.
Diagnostic arrays and nested note/label arrays are copied in both directions.
Lexer/action exceptions propagate. Rendering delegates to existing Codespan helpers.
[User contract](../../parse-results.md).

The original three contracts turn Green ([seed](green-seed.txt)); expanded focused
specs cover severity, rejection without diagnostics, container ownership, semantic
identity and source/config rendering ([expanded](green-expanded.txt)). Generated
consumers compile exact `ParseResult(ResultNode?)` and `ParseResult(Bool?)`
assignments, then execute typed AST, recovery, reuse, params/initial action,
nil/false, rejection and lexer/action exception controls across both grammar
frontends and both generated lexer backends. `make spec-parse-result` is now a
normal dependency of `make spec-crg` alongside all existing C1-C6 checks.

## Acceptance

[Gate records](gates.json) archive exact commands, timing and raw log hashes.
Receipt logs strip ANSI escapes and normalize the workspace path; hashes refer
to the original raw logs. Lint passes 283 files. Default and actual Logos each
pass 1,930 specs; generated lexer contracts pass. The focused suite passes 31
examples. All four generated parse-result consumers pass, including exact type
assignments, recovery, legacy parse compatibility and propagated action/lexer errors.

The full serial CRG aggregate passes: C1 scanner controls; 100 C2 configurations
and pure LAC; 40 C3 configurations/1,060 witness replays/80 acceptance controls;
eight C4 configurations; 48 PSLR runtime configurations/100 event traces; product
smoke (six supported passes/four explicit rejections); absent-directory sample
builds; unchanged tracked example snapshots; new API consumers; CRG frontend and
PSLR fixtures. Generated features, parameter contracts and CLI lifecycle pass.
The full C6 matrix/oracle/performance qualification remains prior retained evidence
at the synchronized baseline; it is not claimed as rerun for this additive wrapper.

Root inventory exits 2 with the same shared-store/export mismatch as baseline:
[raw diagnostic](gate-inventory.txt). No store reset, status mutation, seed export
edit, vendor or dependency update occurred. The original stash stays preserved.
A real fresh clone at `4549bb8`, with local pinned vendor clones and no inherited
store, bootstraps and audits 1,982 rows with the 17 known provider warnings. The
clone stays clean. [Result](committed-clone.json), [log](committed-clone-inventory.txt).
This is structural audit evidence, not new verification eligibility or whole-port
completion. Ordinary counts remain 244 ported / 1,449 partial / 248 intentional
divergence / 41 skipped; the committed seed and pins are unchanged.

E1 is complete at this documented boundary. The next step is a read-only release
review against main. Whole-feature publication to main requires separate explicit
authorization; the previous permission covered the reviewed Command stack.
[Scoped review](review.md).
