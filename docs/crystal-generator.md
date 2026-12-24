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

## Next milestones

1. **Correctness**
   - Further diagnostics/source-range integration for lexer errors and parser errors.
2. **Idiomatic authoring**
   - Native type declarations (`%type name : Type`, generic type expressions).
   - Typed result accessor generated from the start symbol tag.
   - Configurable generated runtime require.
3. **Performance and validation**
   - Benchmark generated LALR/IELR parsers and lexer modes before/after each change.
   - Keep full specs, semantic-value matrix, generator-params matrix, and sample builds green.
