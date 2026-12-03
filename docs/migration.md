# Crystal Usage And Migration Guide

This document summarizes how to run the Crystal port of `lrama`, what is
implemented today, and how to migrate from the Ruby version.

## Running The Crystal CLI

Use Crystal to run the CLI directly from source:

```bash
crystal run src/lrama/main.cr -- --help
```

If you want a faster build for repeated runs:

```bash
crystal build --release -o bin/lrama src/lrama/main.cr
./bin/lrama --help
```

To generate a parser with the built binary:

```bash
./bin/lrama sample/calc.y -o sample/calc_parser.cr
crystal build sample/calc_parser.cr -o calc_parser
```

### Example: SQL Grammar With Lexer DSL

```bash
./bin/lrama examples/sql.y -o examples/sql_parser.cr
crystal build examples/sql_parser.cr -o temp/sql_parser
printf "SELECT id, name FROM users WHERE age > 18 AND active = 1;\n" | temp/sql_parser
```

## Current Capabilities

- Lexer + grammar parser for `.y` files.
- Grammar analysis, LALR state generation, and conflict reporting.
- Crystal code generation with compressed tables and action translation.
- Optional report output (`--report` and `--report-file`).
- Diagram output renders a textual HTML summary of rules (`--diagram`).

## Gaps And Differences From Ruby Lrama

- The default skeleton is `crystal/parser.ecr`; Ruby C skeletons are not supported
  in the Crystal CLI yet.
- Diagram output uses rule text rather than railroad SVGs.
- Some CLI behaviors are present but are no-ops until codegen completes.

## Migration Tips

1. Start by running the Crystal CLI against existing grammars to validate
   lexer and parser behavior (`--report=states,conflicts` is useful).
2. Compare conflicts and warnings between Ruby and Crystal outputs.
3. Keep using Ruby-generated parsers in production until Crystal codegen
   and runtime reach parity.

## Reporting Issues

Include the grammar file and the Crystal command used. If behavior differs
from Ruby, note the Ruby version and provide any `.output` report for
comparison.

## Bitmap representation

`Lrama::Bitmap::Bitmap` remains a `Set(Int32)` rather than Ruby's integer bitset.
Use `from_integer` and `from_array` with bit positions, and pass the resulting
set to `to_array` or `to_bool_array`. Raw Ruby integer bitmap arguments are not
accepted, and positions are limited to Int32 rather than arbitrary-size Integers.

The constructors ignore negative positions, matching Ruby's `1 << negative`
behavior. `to_array` returns ascending positions in a fresh array without
mutating set storage. Boolean conversion returns exactly the requested size,
ignores higher positions, and rejects negative sizes with `ArgumentError`.

The current upstream conversion and `any?` cases are covered by
`spec/bitmap_spec.cr`, with integer bitsets expressed as native sets. `any?`
visits positions in ascending order and stops at the first truthy predicate
result; empty sets do not yield. It preserves the input Set and propagates
predicate exceptions. Raw integer bitmaps remain outside the native API.
Additional cases cover negatives, duplicates, positions above one machine word,
set algebra, bounds, and mutation isolation.

## Mutable action references

`Lrama::Grammar::Reference` is a shared mutable class, matching Ruby Struct
instance behavior. Assignment and array iteration preserve reference identity,
so parameter binding and rule construction retain their field updates. All seven
declared members have typed readers and writers.

Use `reference.dup` when independent field updates are needed. References retain
field-based equality with an exact runtime-class check and consistent native
hashing. Source token equality uses token class and text rather than location.

## Precedence metadata

This describes the retained native b5eba1e compatibility surface. The current
6e5d75d reference instead requires `type:`, `symbol:`, `precedence:`, and
`lineno:` and has no `s_value`; alignment is the next feature in
[the upgrade plan](../plans/parity/upstream-upgrade.md). The API below is not a
claim of current upstream constructor parity.

`Lrama::Grammar::Precedence.new` accepts omitted keyword fields; all five metadata
members default to nil and have typed writers. The existing five-position
constructor remains available. Getters now return nullable values, so callers
must narrow fields before using their symbol, string, or integer operations.
Valid grammar construction still supplies complete metadata.

Comparisons use the current rank only. Two omitted ranks compare equal; exactly
one omitted rank makes `<=>` return nil. Ordering (`<`, `<=`, `>`, `>=`) then
raises `ArgumentError`, matching Ruby instead of Crystal's default false result.
Mutation does not replace or clear the usage collections.

Rank and line fields remain `Int32?`; arbitrary Ruby integers/objects and generic
Struct APIs are not promised. Consumers that need a symbol (grammar preparation
and used-precedence reporting) raise `Precedence symbol not initialized` if it
is absent, rather than discarding the declaration.
