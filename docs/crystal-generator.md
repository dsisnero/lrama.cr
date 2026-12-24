# Crystal generator branch

`main` remains the vendor-tracking parity branch. This branch (`feat/crystal-idiomatic-generator`)
is for making the generated Crystal parser and its authoring experience easier to use,
more idiomatic, correct, and fast. Grammar compatibility with upstream lrama is kept where
it does not conflict with those goals; new conveniences should be additive.

See [Crystal grammar DSL research and plan](crystal-grammar.md) for the proposed `.crg`
syntax, inspiration from LALRPOP/Ragel/ANTLR/Menhir/Lemon, PSLR considerations, and the
phased implementation plan.

## Principles

1. Generated code should read like hand-written Crystal.
2. Common grammars should need few or no type casts in actions.
3. Malformed input should produce diagnostics and recovery, not uncaught exceptions.
4. Generator conveniences must not change parser table semantics or regress runtime speed.
5. `main` stays available as the reference/parity baseline.

## Current branch changes

- Readable generated `token_name` values (`BEGIN`, `STRING`, aliases) instead of numeric token IDs.
- Inferred Crystal casts for action references from declared symbol tags. Non-nullable symbols
  use `.as(Type)`; nullable symbols use `.as?(Type)`. Explicit `$<Type>n` still overrides.
- `Lrama::Runtime::Parser#result : V?` exposes the accepted start-symbol value and resets per parse.
- Lexer DSL pattern parsing distinguishes `/regex/` from `"literal"` by delimiter, so quoted regex
  patterns no longer become literal strings.
- Generated `parse_float` uses Crystal's `String#to_f64` instead of manual decimal accumulation,
  preserving input precision.
- `%define lexer.error_token true` returns located lexer error tokens for parser diagnostics and
  recovery instead of raising on unmatched bytes; default behavior stays compatible.
- Native Crystal type declarations (`%token NAME : String`, `%type rule : Array(Node)`,
  `%nterm ... : Type`) support composite/nullable types in the generated semantic channel.
- Generated `result` accessor narrows to the start-symbol type when it has a Crystal tag.
- `%define native.require "path"` configures the generated runtime require.
- `.crg` Core Phase 1 frontend: `Crg::Lexer`/`Parser`/`Lowerer` with direct CLI
  `.crg` detection and lowering through the existing `Grammar`/`States`/`TableBuilder`/
  `Generator::Crystal` pipeline. Supports typed `tokens do` (regex/literal patterns,
  skip/layout, converter blocks, keywords), `precedence do` (including named levels),
  `params do`, `hooks do`, `initial do`, `rule ... : Type ... end` alternatives,
  named bindings, EBNF `? * +`, groups, built-in combinators (`separated_list`,
  `separated_nonempty_list`, `option`, `preceded`, `terminated`, `delimited`),
  single-line and `<<< ... >>>` action fences, `@span`/`@name` locations, `error`
  productions, and `@[inline]`/`@[public]`/`@[precedence(:x)]` annotations.
  `spec/crg_grammar_spec.cr` covers parser/lowerer contracts and
  `make spec-crg` compiles/runs generated parsers on default and Logos lexer backends.
- `.crg` parameterized user rules instantiate concrete typed helper rules (cached
  by argument signature, including recursive templates); `@[inline]` rules lower
  through Lrama's existing inline rule expansion with compiled Crystal action
  expressions; numeric references inside inline actions are shifted correctly
  for inline positions beyond the first slot; `@span`/`@name` locations are
  rewritten inside Crystal string interpolation as well as ordinary code.

## Next milestones

1. **Finish Phase 1 `.crg` gaps**
   - Type-parameterized user rules (`rule separated<T>(...) : Array(T)`), richer
     error-token/value repair declarations, and explicit `--crystal-grammar` CLI
     flag beyond `.crg` extension detection.
   - Report/diagram hiding of synthetic EBNF helpers and better generated source comments.
2. **Phase 2 `.crg` parity**
   - `fragment` regex definitions, lexer states/modes, `@[public]`/module composition,
     fallible actions, full location API, and docs/migration guide.
3. **Phase 3 PSLR lexical foundation**
   - Structured `TokenPattern` IR, `lex_prec`/`lex_tie`/`lex_no_tie`, layout tokens,
     lexical conflict analysis, and state-profile scanner generation aligned with upstream
     Lrama PSLR.
4. **Performance and validation**
   - Benchmark `.crg` codegen and generated parsers against `.y` baselines.
   - Keep full specs, semantic-value matrix, generator-params matrix, `make spec-crg`,
     and sample builds green.
