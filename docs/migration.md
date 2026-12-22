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

- `.y` lexer/parser with both default and optional Logos grammar frontends.
- Ordered declarations, parameterized/inline rules, tags/typed values, source
  spans/carets, warnings, conflict expectations and strict declaration diagnostics.
- LALR/IELR state construction, conflict selection/counts, counterexample
  paths/derivations and complete grammar/rule/terms/precedence/state/IELR reports.
- Source-shaped CLI options/defines/input ownership, `Lrama::Command`,
  `Logger`, `Reporter` and `Tracer` APIs with actual CLI and generated execution.
- Crystal parser generation with compressed tables, action translation, typed
  semantic values, locations, hooks, parameters, error recovery, CST support and
  both default and Logos generated lexers.
- Linked SVG railroad diagrams with reverse references (`--diagram`).

## Gaps And Differences From Ruby Lrama

- Ruby C skeletons and C header output are not supported; native output is
  Crystal (`crystal/parser.ecr`) with explicit header/error boundaries.
- Source C template `Output`/`Context`/`ERB` and Racc parser internals are
  replaced by `Generator::Crystal`/`TableBuilder`/`GrammarParser`; source-shaped
  aux/code data and equivalent observable behavior are covered by phase evidence.
- Optional Ruby `stackprof`/`memory_profiler` modules are replaced by native
  `Profiler` timing/GC summaries; CLI TTY styling and some error/help wording
  remain deliberate native boundaries.
- Diagram SVG geometry/style and section records follow the documented native format.
- Automatic token codes beyond Int32 raise checked overflow; source arbitrary
  integers, mutable/frozen collection differences and resolver lookup/validation
  re-audit remain explicit deferred boundaries. See
  [full acceptance](../plans/parity/full-acceptance-closeout.md) and
  [residual API boundaries](../plans/parity/residual-api-boundaries.md).

## Migration Tips

1. Start by running the Crystal CLI against existing grammars to validate
   lexer and parser behavior (`--report=states,conflicts` is useful).
2. Compare conflicts and warnings between Ruby and Crystal outputs.
3. Keep using Ruby-generated parsers in production until Crystal codegen
   and runtime reach parity.

## Grammar-Root Library Values

Parsed hook fields now return their located identifier tokens, matching the source
model. Use `grammar.after_shift.try(&.s_value)` for the former String projection;
use the token itself for source spans. The same applies to before/after-reduce,
after-shift-error-token and after-pop-stack hooks. Manual hook assignments take
located tokens rather than strings.

`initial_action` returns `Grammar::Code::InitialActionCode`; `union.code` returns
`Grammar::Code::NoReferenceCode`. Both expose `s_value`, line/column and references,
with the original token at `token_code`. Native raw-token initial-action assignment
still wraps that token. The raw `union_code` view remains synchronized with the
canonical union; its setter can replace/clear it. `set_union` accepts a wrapper
and declaration line and returns the stored Union.

Percent-code entries use `name` and String `code`; native `id` aliases `name`.
Existing positional UserCode constructors for Union/PercentCode are retained as
adapters. Percent-code source metadata remains available in canonical CodeDecl
nodes. Native generated callback and initial-action syntax is unchanged.
[Detailed contract, remaining native boundaries and verification](../plans/parity/grammar-projections.md).

## Reporting Issues

Include the grammar file and the Crystal command used. If behavior differs
from Ruby, note the Ruby version and provide any `.output` report for
comparison.

## Bitmap representation

`Lrama::Bitmap::Bitmap` uses `Set(Int32)`, restored after the packed-word
experiment because runtime speed and correctness are the current priorities.
The recorded grammar timings did not establish a speed benefit for packed
storage. [Measurements](../benchmarks/bitmap_storage.md) retain its memory wins
and timing/sparse-storage regressions; the packed implementation remains in Git.
No new dependency is required.

```crystal
bits = Lrama::Bitmap.from_array([0, 64])
bits << 128           # set
bits.includes?(64)    # test
bits.delete(64)       # clear
other = Lrama::Bitmap.from_array([0, 256])
combined = bits | other
shared = bits & other
```

Union, intersection and `dup` produce independent sets; equality and hashing
compare contents. Do not mutate a bitmap while it is used as a Hash key.
Use `Bitmap.to_array` for ascending bit positions: raw Set enumeration follows
insertion order. `Bitmap.any?` visits a sorted snapshot and stops at the first
truthy result, even if the predicate mutates the original bitmap. Exceptions
propagate. `clear` empties storage, and `delete` reports whether a bit was present.
The experimental packed class's Boolean `[]`/`[]=` API is retired; use the Set
operations above to set, clear and test membership.

`from_integer` and `from_array` accept Int32 bit positions and ignore negatives,
matching Ruby's singleton shift behavior. Boolean conversion returns exactly
the requested size, ignores higher positions and rejects negative sizes.
Raw Ruby integer bitset arguments and arbitrary-size positions remain unsupported.
Native specs retain the upstream conversion/predicate cases and check independent
membership/algebra expectations over 500 deterministic Boolean-array model steps.

## Conflict counts and expectations

Conflict counts follow the pinned Ruby behavior: shift/reduce counts unique
lookahead tokens per state; reduce/reduce counts each additional reduction per
token. They are not counts of pairwise conflict records. Precedence-discarded
shifts/reductions do not contribute unresolved conflicts. Reports and warnings
use the same state counts.

When `%expect N` is present, the final automaton must have exactly N shift/reduce
conflicts and zero reduce/reduce conflicts. Without `%expect`, validation allows
conflicts. The CLI validates after IELR recomputation and reporting, before
replacing generated parser output; mismatches log both error categories and
return status 1. Warnings and errors use the caller's supplied error stream.

Native library `States.validate!(logger)` raises `States::ConflictError` on a
mismatch, allowing the caller to recover. Ruby terminates via SystemExit instead;
this is an intentional native library divergence. CLI error text/status agree.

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

## Lexer-token contracts

Tokens now support `loc` as an alias for the stored location, and IO insertion
uses their complete value/location display. `Tag#member` handles short/malformed
String inputs like the pinned source. Integer lexemes use source leading-zero
semantics: `0012` converts to octal 10, and `08`/`09` fail eagerly while lexing.
Integer construction/lexing now exposes a numeric `s_value`; the native String
adapter retains its original text and `value` provides a checked Int32 reader.
Native Boolean defaults and grammar integer limits are recorded in [the token contract](../plans/parity/lexer-tokens.md).

## Declaration-code records

`grammar.printers`, `destructors` and `error_tokens` now hold their corresponding
Printer, Destructor and ErrorToken objects through preparation and symbol binding.
Printer supports typed `ident_or_tags=`, `token_code=` and `lineno=` setters;
printer/error-token arrays can be replaced before preparation. Use `add_printer`,
`add_destructor` or `add_error_token` for appending source-shaped records. Native
`targets`/`code` readers still alias `ident_or_tags`/`token_code` on these records.
The standalone `CodeDeclaration` constructor remains available, but generic
CodeDeclaration values no longer belong in these typed arrays. See
[the full contract and native boundaries](../plans/parity/declaration-code-projections.md).

## Auxiliary code projections

`grammar.aux` is now the canonical storage for prologue/epilogue text and first-line
metadata. Root setters and native root readers forward to that same object; edits
through either view are immediately visible through the other. Generated output
reads `aux` at render time, including edits after generator construction. Setting
text to nil clears it without clearing line metadata; an empty String remains
empty. Native line metadata remains Int32. See [the contract](../plans/parity/auxiliary-code-projections.md).

## Parameterized rule construction

`Grammar::Parameterized::Rule.new` now accepts source `is_inline:`. Native
`inline:` and the positional fifth Boolean still work; if both keyword names are
provided, explicit `is_inline:` wins, including false. Parsed declarations use the
source keyword. Parameter/RHS arrays remain shared, required-parameter count is
captured at construction, and display reflects current parameter contents.
Inline action substitution now slices by character offsets, preserving Unicode
text before references. See [the contract and bounds](../plans/parity/parameterized-rule-contracts.md).

## Programmatic parameterized registries

`grammar.parameterized_rules` now reads the stored resolver's current rules array.
Replacing `parameterized_resolver.rules`, appending through either view or using
root append/prepend helpers keeps one canonical view. Prepending returns a fresh
concatenation, including empty/aliased prefixes, without mutating input arrays.
Make definition edits before prepare; later edits update the registry but do not
rewrite lowered rules or clear created-LHS IDs. Inline cycle validation runs before
expansion and rejects injected recursion with the source message. See
[the contract and lifecycle bounds](../plans/parity/parameterized-registry-projections.md).

## Feature-flag readers

`Grammar#locations`, `#required` and `#no_stdlib` now expose the source bare
Boolean readers. Existing native predicate readers and Bool setters remain.
Stdlib loading, Required warnings and generated location branches use the bare
readers; overriding a native predicate alone does not alter those consumers.
Location inference retains an explicit true flag or detects actual normalized
rule action references, excluding protected strings/comments and initial-action
code. Ruby's arbitrary truthy values are outside the native Bool contract.
See [the completed phase and evidence](../plans/parity/grammar-feature-flags.md).

## Normalized rules and lookup storage

`Grammar#rules=` and `#sym_to_rules=` now retain supplied typed collections and
shared rule/bucket identities. Each store is independent. Assigning or clearing
one does not rebuild the other; use an explicitly fresh index followed by
`fill_sym_to_rules` when a rebuild is intended. Filling appends without clearing
and returns the current rules array. Keep valid rule IDs and the initial accept
rule when generating states or output. Already-built states are not invalidated.

Optional native lookup ignores Hash defaults and fill skips unresolved LHS values;
Ruby honors defaults and raises for an unresolved LHS. Those existing limits,
typed collections, Int32 numbers and repeated-preparation boundaries remain
partial. See [the scoped evidence](../plans/parity/normalized-rule-projections.md).

## Rule-builder registry

`Grammar#rule_builders=` retains the supplied typed array and builder identities.
Edit the registry before one preparation; `add_rule_builder` appends to the current
array and returns it. Factory builders retain supplied counters and the grammar
resolver. Inline expansion replaces the array, so a retained pre-prepare array is
not the expanded registry. Replacing builders after preparation leaves existing
normalized rules and index storage unchanged. Ruby RHS freezing and native writable
collections remain an explicit boundary. See [scoped contracts and execution](../plans/parity/rule-builder-registry.md).

## Type declaration registry

`Grammar#types=` retains supplied typed arrays and Type records. Replace records
or reorder/clear/reappend before preparation: declarations apply in order, and a
later nil tag clears an earlier tag. `add_type` appends to the current array and
returns it; source token input allocates an Id while retaining the tag. Replacing
types after preparation does not reassign existing symbol tags. Synthetic explicit
reference tags now have nil sites in both implementations; the prior phase
archive retains its original metadata difference. See [complete snapshots and scoped checks](../plans/parity/type-declaration-registry.md).

## Locationless synthetic tags

Token `location` and `loc` now return an optional Location. Base/Tag construction
can omit it or pass nil; explicit action-reference tags carry nil while parsed
action/token sites remain intact. Use the native `location!` guard where a source
occurrence is required, or handle nil when inspecting synthetic metadata. Parser
nodes still require actual locations. Coordinate access without one raises
`Token has no source location`; Ruby raises NoMethodError for that case.
See [paired provenance, lowering and execution](../plans/parity/synthetic-tag-locations.md).

## Locationless Empty tokens

Empty construction now permits an omitted or nil location and retains `%empty`
text. Existing located construction retains the exact site. A locationless Empty
can be inspected; the native token-to-node adapter requires a real site and rejects
before changing a builder. Source nil-location nodes fail when add_rhs accesses
their line. Located Empty nodes lower to nullable productions and work through
parameterized/inline/factory alternatives. [Contracts and execution](../plans/parity/locationless-empty-tokens.md).

## Integer-valued tokens

Construct Int with an integer and an optional location to retain its source value,
including large BigInt values. Both lexers decode decimal/octal text into integers.
The existing located String constructor retains raw text and its native value
adapter; these storage modes remain distinct. Use text_value only for textual
consumers: it rejects numeric data instead of converting it to a name. Numeric
%expect/token fields still enforce native Int32 bounds. [Contracts, complete
boundary records and generated execution](../plans/parity/integer-token-values.md).
