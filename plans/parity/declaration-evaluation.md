# Declaration nodes and ordered evaluation — next active area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
RHS/action nodes and raw Id/location lowering are complete. Native parsing still
mutates Grammar eagerly and maintains old declaration records alongside tokens.
Current upstream parsing produces Grammar.nodes and then calls evaluate_nodes.

## First feature and source

Read lrama/parser.y's parse entrypoint, Grammar#evaluate_nodes/_evaluate_nodes,
Node::Rule/ParameterizedRule, Token/Symbol and declaration node classes, and the
nearest parser/grammar fixtures. Compare native GrammarParser, Grammar's
TokenDeclaration/SymbolGroup/PrecedenceDeclaration records and declaration/code
helpers before introducing anything. Replace the existing path rather than
maintaining two evaluators, node streams or resolvers.

1. Characterize declaration order, source locations and observable parse/evaluate
   timing. Begin with TokenDecl, TypeDecl, NtermDecl, StartDecl, precedence and
   Rule/ParameterizedRule paths, then account for every supported configuration,
   hook/code, prologue/epilogue and extension declaration before feature closeout.
2. Emit one ordered node stream and evaluate it using the existing symbols,
   Ids, builders and resolvers. Remove eager side effects and superseded record
   storage where replaced. Native convenience readers should derive from the
   canonical model. Keep Crystal lexer extensions explicit.
3. Preserve aliases/tags, named/typed actions, reference caches, LHS/RHS sites,
   literal validation, reused parameterized identities, midrules and checked
   rule-ID consumption. Evaluate nodes once in the parser's normal flow; do not
   accidentally duplicate declarations or start guards while adapting callers.
4. Reproduce the known no-rule input `%%\n%%\n` from
   rule-lowering/parser-empty-input.json. Upstream rejects it during parsing;
   native currently reaches normalization. Add source-backed syntax/phase tests
   alongside the direct normalization guard. Characterize EOF and missing-rule
   variants rather than only special-casing the recorded second delimiter.
5. Keep token redeclarations, character-code allocation, array freezing and full
   parser/Rule equality claims partial until their actual behaviors are checked.
   Split a further coherent feature when needed, recording the completed node/
   evaluator boundary rather than marking all declarations ported from metadata.

## Gates and following work

Run lint/test/inventory/build, spec-lowering, spec-actions (unfiltered declaration
probe), spec-counter, spec-identity, spec-precedence, Logos/generated lexers and
Alys, plus focused current upstream parser/grammar specs. Preserve intake
snapshots and update known differences as they are actually resolved. Refresh
Where we are, commit and sync before starting the next feature.

Then finish scoped resolver/parser audits (redeclarations, characters, precedence
sorting/freezing), state/IELR and output areas in the upgrade plan. Keep the
current reference pin, regex vocabulary and current manifest scope.
