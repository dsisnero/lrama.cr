# Declared semantic values: scoped evidence

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

## Red and Green

The actual CLI generated `temp/semantic-values/ast.cr` from
`spec/fixtures/semantic_values/ast.y`. Before implementation,
`crystal build temp/semantic-values/ast.cr` failed with the primitive reduce
return union rejecting AstNode ([Red](red-ast.txt)). An earlier incorrect fixture
class name was setup failure and is excluded. The generated parser now compiles
and prints `(add 12 30)` / `status=0` ([Green](green-ast.txt)).

A separate paired execution Red found object-valued EOF repair returning status 1
instead of source status 0 ([diff](red-repair.txt)). Source
`template/bison/yacc.c::yy_process_repairs` drains default reductions after a
simulated shift. The shared native engine now follows that closure. Its exact
local state expectation changes from [0,1] to source-equivalent [0,4]; the following
PLUS state assertion remains [0,4,8]. The repair case now returns object value 9,
status 0 and one diagnostic. Existing panic/recovery traces also pass.

## Observable integration scope

`make spec-semantic-values` builds sixteen source C programs (18 parses) and eight
native Crystal programs (72 parses), covering eight scenarios under LALR/IELR,
both grammar frontends and both generated lexer modes. Full stdout must match
`execution.expected`, obtained from source C union/struct/pointer execution.
The native grammar uses Crystal type tags/action syntax; textual output parity
between different target languages is not claimed. Objects are real references,
structs remain values; no string/handle table substitutes are used.

Cases cover recursive ASTs, object identity through implicit/default and midrule
actions, nullable empty actions, structs, namespace-local aliases, manual object
lexers, parse/lex parameters, initial action and shift/reduce hooks, locations and
object-valued repair tokens. The tree case also reuses the parser through
`parse_with_cst`; this proves typed entrypoint compatibility, not full CST creation.
Four additional actual CLI-generated AST binaries compile and execute across both
frontend/generated lexer modes. Complete outputs and exact counts are in
[generated-execution.json](generated-execution.json).

Seven native API/generator specs pass ([focused Green](green-api.txt)). The shared
runtime replay retains 15 scenarios / 24 parses in each of eight binaries and six
source-generated C hook-trace programs. Default and Logos suites pass 1,570 tests.
[Gate results and log hashes](gates.json) include lint, build, Alys, source RSpec,
inventory and native discovery/reconciliation.

## Ledger and evidence limits

[Verification](verify.json), [fresh check](check.json) and
[effective configuration](effective-config.json) capture revision 191. Each
collector compares sixteen complete LALR/IELR graph records; these counts are
state checks, not generated semantic runtime tests. Runtime executions are the
separate integration gates above. [Reconciliation](reconciliation.json) retains
Ruby's source-only callable/signature limitations and the native generic engine.
Output and user_actions stay partial; no whole-Output or ported claim is applied.

Primitive Runtime::Parser/Token/Lexer interfaces remain supported. Declared simple
nonprimitive constant tags select a nullable typed channel; C member tags retain
legacy mode. Namespace-local aliases work; qualified/generic tag syntax is outside
the source tag grammar. `ParserNameSemanticTypes` is a reserved generated module.
C ownership/destruction, dynamic Ruby interfaces and full CST construction are
not certified by this phase. Inventory retains its unchanged seventeen source
provider warnings; discovery is not runtime parity proof.

Reproduce: `make spec-semantic-values`, `make spec-runtime-execution`,
`make lint test spec-logos build spec-alys`, and configured `make inventory`.
Use `PORTING_WORKFLOW=plans/semantic-values-workflow.json` and the documented
Porting environment for fresh verification/check in the current project store.
