# Auxiliary code projections and output consumers (queued)

Next after [declaration-code contracts](declaration-code-projections.md). Follow
the [required feature loop](../../AGENTS.md#required-feature-loop); this is a queued
scope, not parity evidence or authorization to change reference/dependency pins.

## First regression and source evidence

Read `lrama/lib/lrama/grammar/auxiliary.rb`, grammar evaluation and the source
`lrama/template/bison/yacc.c` prologue/epilogue uses of `output.aux`. Native
evaluation copies the same fields into both `grammar.aux` and independent root
properties; `src/lrama/generator/templates/parser.ecr` reads the root properties.

Add a regression that parses a grammar, then changes `grammar.aux.prologue` and
`epilogue` before generation. Expect the new snippets to appear and execute in
the generated parser. Confirm the current native output still uses stale root
copies before fixing the contract. Assert canonical metadata/clear behavior too;
keep the native root-property compatibility decision explicit.

## Integrated scope and exit checks

Compare complete auxiliary text/line/default/mutation observations with the
pinned source, including parsed declarations and direct public setters. Integrate
the canonical representation with grammar evaluation and native output. Preserve
native Crystal/C syntax boundaries and existing location/diagnostic evidence;
do not add a resolver lookup re-audit or unrelated template API work.

Red must become Green, and updated prologue/epilogue code must execute with both
frontends/generated-lexer modes. Run lint, both spec suites, inventory and affected
declaration/output/runtime integrations. Record commands, complete paired outputs,
remaining native bounds and any reviewed scoped receipts. Update the ledger/export,
parity plan and an actionable next phase with its first regression and exit checks;
commit/sync the complete feature before advancing.
