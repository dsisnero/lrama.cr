# Declared semantic value types and AST execution (queued)

The generator works for the current runtime's primitive values. A remaining core
capability is declared user-defined semantic objects: source `%union` can hold
structs/pointers used to build ASTs, while `src/lrama/runtime/token.cr:3` fixes
Runtime::Value to primitive scalar/string/byte-slice types plus nil. Prioritize this
runtime capability before the remaining sparse-rule data API phase.

First Red: generate and compile a small `%type <AstNode>` expression parser whose
actions return an AstNode with child nodes. Record the actual value-type error,
then support declared semantic types through generated tokens, lexer converters,
value stacks, reduction results and action casts. Preserve the existing runtime
API and primitive-only generated parsers where possible; inspect the parser/token
interfaces before choosing the generic/type-union design.

Cover object identity through default actions and midrules, recursive ASTs,
struct values, primitive tokens with object nonterminals, nullable/empty actions,
parameters/hooks and recovery. Compare complete tree/value/location/status/trace
outputs with source-generated C union/pointer parsers. Both frontend and generated
lexer modes must compile and execute; do not replace real object values with
string serialization, global side tables or integer handles to make tests pass.

Exit: source-derived Red/Green and API compatibility tests, generated AST execution
and existing runtime/lexer/CLI consumers, lint/test/inventory, qualified ledger
records and next sparse-rule/state phases, then commit/rebase/push/clean sync.
