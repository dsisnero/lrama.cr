# Declaration nodes and ordered evaluation — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Implemented boundary

GrammarParser now builds one ordered Grammar.nodes stream, then calls
Grammar#evaluate_nodes after syntax parsing succeeds. The evaluator handles
configuration, hooks/code, prologue/epilogue, params, symbols, precedence,
ordinary rules and parameterized rules. Rule lowering retains Symbol::Id,
independent locations/aliases and current RHS/action nodes. Normalization does
not evaluate the stream again.

The three obsolete parser-input records (TokenDeclaration, SymbolGroup and
PrecedenceDeclaration) and their storage were removed. Convenience readers now
derive from declaration nodes. Crystal lexer declarations and retained lexical
history use explicit NativeLexerDecl/NativeToken extensions in that stream;
there is no parallel parser evaluator. Materialized runtime code records remain.

Token/Symbol tags are mutable and share their token payloads. Precedence rank
increments once per directive, including mixed-tag directives. Every parameter
block is collected; %param appends to both lex_params and parse_params.
%nterm rejects an already declared terminal during evaluation. Recursive literal
validation retains source sites before conversion to location-free Id values.

## Source-backed corrections and evidence

`make spec-declarations` runs scripts/audit/declaration_nodes.{rb,cr} against
spec/fixtures/declarations/ordered.y and compares all output without filtering:
node kinds/order/spans, token fields and tags, options, repeated define effects,
plural/common parameters, hooks/code, precedence, parameterized/ordinary rule
builders and counts before/after prepare. Four epilogue endings cover no body,
no newline, one final newline and two final newlines. Nine syntax/semantic cases
cover EOF, missing delimiters, empty sections, rule-section declaration
terminators, implicit empty RHS, terminal/nonterminal collision and non-ASCII
literals. Native specs also exercise manual nodes and shared mutable tags.

The historical empty-rule-section mismatch in
[parser-empty-input.json](rule-lowering/parser-empty-input.json) is resolved:
`%%\n%%\n` now rejects during parsing, as do related missing-rule/EOF cases.
The direct no-rules normalization guard remains separately tested. Intake
snapshots are unchanged.

Three old parser assertions from host commit 8aeae4b were corrected using the
current reference: prologue handling no longer leaves fake empty-code/closing
marker tokens in lexical history; epilogue first line is delimiter line + 1;
Ruby's end-of-input marker excludes one final newline from epilogue text and its
span. The complete paired oracle records these behaviors, including empty
parameterized RHS locations ending at the colon.

## Deliberate remaining boundaries

The ledger keeps these declaration classes/evaluator rows partial. This change
characterizes the ordered model, not every constructor domain or Root API:

- Numeric metadata uses native Int32; arbitrary Ruby Integer/object inputs are
  not fully covered. Native arrays remain mutable and Rule equality/defaults
  remain partial.
- The Root callback/string and initial/union/percent-code boundaries recorded at
  this checkpoint are now resolved by [grammar-root projections](grammar-projections.md).
  Hooks retain source tokens, initial/union values use typed wrappers, and percent
  code exposes source strings. Other native root collection records remain scoped.
- [Plural generated params](generator-params.md) now consume the ordered arrays.
  Singular readers remain compatibility views; native type syntax and the C
  output/public Output API remain distinct.
- Terminal redeclarations, alias reconciliation and resolver source diagnostics
  are now characterized in [terminal resolution](terminal-resolution.md). Character
  code assignment and precedence sorting/freezing remain partial or unaudited.
- Native fallback lexical-history nodes and lexer directives are extensions;
  successful corpus comparison does not establish whole-parser parity.

## Verification and next area

Native lint/test/inventory/build, declaration and prior scoped oracles, Logos
(including generated lexer) and Alys are required closeout gates. Focused current
upstream parser/grammar RSpec passes 196 examples; reference tests are unchanged.
Gate counts and the current checkpoint live in [the entrypoint](../parity.md).
Scratch reports live under temp/declarations and are reproducible with make.
No dependency/reference update or new regex-automata runtime issue was needed.

Following feature (now complete): [terminal declaration resolution](terminal-resolution.md), then the
remaining parser/resolver and state/output areas in the upgrade plan.
