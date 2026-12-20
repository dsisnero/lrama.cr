# Auxiliary code projections and output consumers (complete)

Completed 2026-12-20 against `ruby/lrama v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Reference/dependency pins and
resolver selection remain unchanged; no deferred lookup/validation re-audit occurs.

## Red → Green

```bash
CRYSTAL_CACHE_DIR="$PWD/.crystal-cache" crystal spec spec/auxiliary_code_spec.cr
```

Before implementation, all four examples failed: rendering after direct aux edits
still contained OLD_PROLOGUE/OLD_EPILOGUE, clearing aux left stale output, root
writers failed to update aux, and root readers ignored aux text/metadata. After
implementation the same four examples pass. Final review added a fifth Red for
a subclass overriding the public aux reader: source writers address stored `@aux`
directly, while the first native draft dispatched through that reader. It failed
with expected stored prologue / got nil; all five examples are now Green.
[Archived logs](../receipts/auxiliary-code/README.md) retain the complete actual
failure and Green output.

## Integrated behavior

Auxiliary is the single storage object for prologue, epilogue and their first-line
metadata. Source-compatible root writers address stored `@aux` directly, including
when a subclass overrides the public reader. Native root readers remain compatible
views of that same object. Duplicate root instance
variables and evaluation copies are removed. The native template reads aux at
render time, so an already constructed generator observes later edits and clears.

Text and metadata remain independent. Nil clears text without changing its line
number; empty String stays distinct from nil. Parsing repeated prologues and empty,
multiline, CRLF and Unicode epilogues retains the source field values and line
conventions. Prepare preserves both the object and its current fields.

## Evidence and completion scope

`make spec-auxiliary-code` compares 21 scoped observations per frontend against
[the source oracle](../../spec/fixtures/auxiliary_code/oracle.jsonl), using independent
[Ruby](../../scripts/audit/auxiliary_code.rb) and [Crystal](../../scripts/audit/auxiliary_code.cr)
collectors. Complete auxiliary snapshots, defaults, setter returns, nil/empty and
Int32 metadata extremes are compared. Actual source Output/native Generator
instances are constructed before successive edits; snippet occurrence counts and
ordering explicitly assert inserted/removed content. This scoped output projection
does not compare unrelated C/Crystal program text or line-directive machinery.

The same gate compiles four native frontend/generated-lexer combinations and one
source C parser. Both prologue and epilogue are replaced after consumer construction.
Complete stdout must agree: updated prologue value 23, grammar action value 23,
updated epilogue and successful status. The source fixture uses the pinned pure
parser's YYSTYPE/YYLTYPE callback signatures; a corrected fixture signature mismatch
was a harness issue, not contract Red evidence. No source implementation was edited.

[The workflow](../auxiliary-workflow.json) captures source library/templates,
native/dependency sources, specs, collectors, execution fixtures and configuration.
[Verification/completion records](../receipts/auxiliary-code/README.md) cover the 21
scoped direct observations each; generated execution is a separate gate and is not
included in receipt counts. The exact new completion claim is the root prologue
writer's UTF-8 String/nil assignment/delegation/return contract. Broader Grammar,
Auxiliary and Output APIs and other line/integer domains remain partial.

Shared gates pass: lint 197 files; default and Logos suites 1,377 examples each;
Logos generated lexer, build, Alys, inventory and real reconciliation/worklist.
All 206 unchanged source Output/Parser examples pass. Declaration/root oracles
and the final runtime replay pass: 192 native parses across eight programs and
six complete source C trace comparisons. Nine rows were reviewed; the prologue
writer is completed, and eight broader API/class rows retain explicit boundaries.

## Native boundaries and handoff

Native text is String/nil and metadata Int32/nil; Ruby supports wider integers and
its dynamic object APIs. Native root getters are an extension; source exposes aux
and root writers. Native output retains Crystal syntax and its existing line
mapping convention, rather than claiming the source C template/header/public
Output APIs. String mutation/freezing and byte encodings outside native UTF-8
remain outside the scoped completion. [Migration](../../docs/migration.md#auxiliary-code-projections).

Next: [parameterized rule declaration contracts](parameterized-rule-contracts.md),
starting with Red for the source `is_inline:` constructor keyword and checking
ordinary/inline declaration lowering and generated consumers.
