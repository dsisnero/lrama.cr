# Output-derived parser class names

Integration status: the three reviewed Command repairs passed
[clean acceptance](../receipts/command-stack-integration/README.md); publication
to main awaits explicit approval after automatic review blocked the default push.
Earlier branch/unmerged and next-handoff notes below describe their original
checkpoints; current ordering is canonical in ../parity.md.

Active on `fix/command-class-names`, based on the published Command IO review
`1458351`; neither review branch is merged into main. The user authorized this
queued phase after the previous handoff. Root store/stash stay preserved.

## Next / source / Red

Pinned Ruby Command accepts `-o int32.c` and the generated parser compiles/runs.
Native Command accepts `int32.cr` but emits `class Int32 < Lrama::Runtime::Parser`;
actual compile fails because Int32 is already a struct. This is a supported-file
output failure, not a grammar/setup failure. Read only Command render_output /
parser_class_name, Generator::Crystal name consumption and nearest source Command
specs for this phase. Vendor pins and ordinary parity counts stay unchanged.

First actionable task: add and run focused public Command regressions for the
observed core-type collision, then use a deterministic explicit reserved set with
a Parser prefix. Keep ordinary names, existing digit-leading fallback and empty
basename fallback. Do not derive names from whichever dependencies happen to be
loaded in the generator process. Fixture cases define 126 exact reserved constants: the union introduced by the
generated runtime and optional Logos lexer dependency, restricted to identifiers
that basename derivation can produce (it removes underscores). A compiled runtime
namespace probe checks both backend imports against this committed policy; newly
introduced or stale reserved constants fail the gate. The table is deliberately
independent of the grammar frontend or unrelated generator-process imports.
Fixture cases define the exact supported set;
there is no claim to detect arbitrary consumer-defined classes/lexer constants.

## Integration / acceptance

Compile and execute every reserved-name fixture through default/Logos grammar
frontends and default/Logos generated lexers. Preserve prologue visibility and
Int32/custom AST value channels; retain ordinary and numeric output path controls.
Compare a source C filename control. Keep existing Command IO/lifecycle/report
behavior and normal default/Logos specs. Run lint/preflight/real isolated inventory;
refresh scoped partial evidence through real Porting, never exported status edits.
Review/commit/pull-rebase/push and verify clean sync, with a concrete next handoff.
No convenience API, residual sweep or resolver re-audit is authorized by this phase.

## Observed Red / implementation

Fresh baseline: isolated preflight/lint (223), 1,626 specs and inventory pass.
The root baseline passes lint (280) and 1,895 specs; inventory retains the known
nine missing references in the preserved store. Actual source int32.c executes;
actual native int32.cr compilation fails with `Int32 is not a class, it's a struct`.
Before production changes, the public Command suite runs sixteen examples and
fails seven core-name regressions. The prior nine examples remain Green.

Green uses an explicit string case table, prefixes Parser for those names, and
retains digit/empty/ordinary name derivation. The first 38-type matrix passed,
but a scope review found uncovered unavoidable names (File, Time, Exception).
The repaired gate covers the full derivable namespace, not just fundamental types.
Each of 132 paths (126 reserved, six controls) generates typed Int32/custom AST
consumers with prologue code; 528 parses cover both frontends and generated lexers.
Generated files and their full outputs must agree between grammar frontends.
Batches keep duplicate Parser fallback controls in separate compilation units.

## Concrete next handoff

Stop at review of the stacked `fix/command-class-names` branch; it includes the
published Command IO parent and is not merged into main. Arbitrary constants
introduced only by consumer prologue code remain outside this reserved policy.
The declared semantic-type portion is now qualified; [current repair and handoff](command-semantic-names.md).

Original queued probe: first generate `ast_node.cr` from the maintained
AST fixture, adjusting its consumer reference to AstNode, then compile it against
its prologue-defined class AstNode. Add a Red only if an actual supported mismatch
is observed. Source evidence: Command accepts output paths without class semantics;
native template emits prologue before its derived parser class. Acceptance must
preserve ordinary/runtime/numeric names, user AST type visibility, typed channels,
both grammar and lexer modes, old-output failure behavior and normal/SQLite gates.
No consumer-name detection or resolver/residual review begins in this phase.

## Exit evidence — complete reviewable handoff

Lint 223 files; default/Logos 1,633 specs each; classname, Command IO, CLI lifecycle
and report integration; 17 unchanged upstream Command specs; preflight and real
isolated inventory all pass. Known provider warnings remain 17. Fresh Porting
verification executes 132 source/default/Logos contracts each (396 total), zero
skips, eligibility true. Run/render partial rows gain scoped references/notes at
isolated revisions 3 through 5; no status changes or complete mutation.
[Receipts](../receipts/command-class-names/README.md) retain Red/Green, exact runtime
namespace observations, gate hashes and the partial reconciliation limitation.
