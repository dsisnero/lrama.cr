# Declared semantic value types and AST execution (complete)

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). This capability phase closes
real object/struct semantic values through generated parsers; it does not certify
all Output APIs or the entire port. [Receipts](../receipts/semantic-values/README.md).

## Red, implementation and Green

The actual CLI generated an expression parser with `%type <AstNode>`. Before the
change, compilation failed because reduce returned AstNode outside Runtime::Value's
primitive union. The corrected fixture class name is Ast, derived from ast.cr;
the earlier undefined Parser constant was setup failure and is excluded from Red.
The generated AST now compiles and prints `(add 12 30)` and status 0.

ParserCore(V,T,L) shares the existing algorithm. Parser preserves the primitive
facade; TypedParser/TypedToken/TypedLexer carry nullable declared values, real
object identity, structs and locations. Nonprimitive constant tags produce a
per-parser SemanticTypes module; namespace-local aliases resolve correctly.
Primitive and C member-tag generation retains the existing runtime interfaces.
The generated module name is reserved and documented in development.md.

Paired execution found a second real Red: source inserts an SVNode-valued NUM at
EOF and returns status 0; native returned 1. Source yacc.c::yy_process_repairs
continues default reductions after consuming a simulated token. The shared engine
now does so. The exact simulation expectation changes from [0,1] to [0,4], while
its following PLUS state assertion is unchanged. Repair now produces value 9,
status 0 and one diagnostic; existing panic/recovery traces still agree.

## Integration and exit evidence

- Eight C/Crystal scenarios cover recursive ASTs, identity/default and midrule
  propagation, structs, nil/empty actions, namespace aliases, parse/lex parameters,
  hooks, manual object tokens and object-valued EOF insertion. Full stdout includes
  identity, tree/value, location, hook counts, status and diagnostics.
- Sixteen source C programs execute 18 parses under LALR/IELR. Eight Crystal
  programs execute 72 parses across both frontends/generated lexer modes. Four
  additional actual CLI-generated AST binaries execute successfully.
- Typed CST entrypoint/parser reuse compiles and reparses; full CST construction
  is not claimed. No string serialization, global side tables or handles replace
  object values. C union/pointer syntax and native Crystal tags are explicit
  backend differences.
- Seven focused specs and both 1,570-example native suites pass. Lint inspects 212
  files; build/Alys, existing runtime replay (24 parses in each of eight binaries,
  six source C trace programs), source Code/Grammar RSpec (55 examples), inventory
  and typed reconciliation pass. Inventory retains 17 baseline provider warnings.
- Revision 191 stores two scoped Output decisions: user_actions remains partial,
  Output changes missing to partial. No ported completion is applied. Fresh
  verify/check is eligible for sixteen full state-graph records per collector;
  semantic runtime execution is separately recorded in the integration gates.

## Boundaries and next

Simple uppercase constant tags select the typed channel; lowercase C member tags
remain legacy mode. The source tag grammar does not accept qualified/generic type
expressions; namespace-local aliases provide the tested path. Native generic
interfaces, C ownership/destruction and dynamic Ruby APIs remain explicit native
boundaries. Whole-Output parity and full CST construction remain outside this
phase's claim.

Next: [sparse rule contracts](sparse-rule-contracts.md), starting with a failing
constructor test for omitted `_rhs`/`rhs` nil values, then replacement identity,
sparse queries, guarded prepared consumers and complete integration. Broader
state/report/CLI and full acceptance/ledger closeout remain in the
[complete-port roadmap](port-completion.md).
