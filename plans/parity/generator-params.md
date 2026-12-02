# Plural parameters in generated Crystal APIs — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Implemented behavior

Generator::Crystal now consumes Grammar.parse_params/lex_params instead of the
singular last-param views. One template emits every typed getter and constructor
argument in declaration order. Common %param blocks participate in both ordered
lists. The parser keeps debug as the final optional argument; the lexer keeps
input first. With no parser parameters, the inherited constructor is retained.

Each list is parsed and validated once per render, before emitting the prologue.
Empty/whitespace-only blocks are ignored without erasing earlier declarations.
Invalid earlier declarations can no longer hide behind a valid last block.
Duplicate names within each class, Crystal keywords/ignored-name underscore and
known runtime-field collisions produce ArgumentError with the relevant directive
and name. This includes parser debug and lexer input/index/state storage, as well
as parser/CST internal fields. Names are checked separately for the two classes;
a common name belongs to each class once.

Grammar's singular readers remain explicit last-element compatibility views for
existing AST callers. Generation no longer consumes them. There is no second
parameter model, generator or template.

## Native target and remaining boundaries

Parameter declarations use native `name : Type` syntax. Names begin with a
lowercase letter or underscore, followed by word characters. The type text is
passed to Crystal; general type resolution and other user-defined method/type
conflicts remain compiler diagnostics. This is not C declarator parsing or a
port of Ruby Output's C signature API. Declared parameter syntax is validated
for both lists; lexer fields are emitted when a generated lexer exists. External
lexer constructors remain owned by their callers.

Generated lexer contexts are stored in getters/constructor fields. Native lexer
DSL rules still use their existing fixed conversions; this feature does not
introduce custom lexer action syntax. Parser actions can use every context
field, including shared reference objects. Ruby Output aggregate rows are not
signed off; only the two ordered parameter-output boundaries receive scoped
partial evidence.

## Characterization and verification

`make spec-params` runs spec/integration/generator_params.sh. Five checked-in
fixture grammars (zero, single common, multiple separate, mixed common/specific,
and empty blocks) compile and execute with both default and Logos generated
lexers: ten generated programs. Exact expected output checks constructor order,
getters, parser actions, successful tokenization/parsing, retained earlier
parameters and shared Array identity/mutations.

scripts/audit/generator_params.{rb,cr} compare all raw ordered param strings for
those five fixtures, including empty/whitespace blocks. Ruby's input adaptation
removes only the native %lexer block, which Ruby does not support; declaration
payloads are unchanged. Native fixture execution is the API oracle for the
chosen Crystal output target, not a claim of byte-identical C output.

At host 27dc4e4, the initial eight focused specs all failed. Eighteen regression
specs now cover plural rendering, ignored empty blocks, malformed early blocks,
within-class duplicate/common names, constructor/runtime/CST collisions,
keywords and invalid identifiers/type omissions. Integration and initial/current
spec logs are reproducible under temp/generator-params.

Closeout gates: lint (147 files), native/Logos suites (260 examples each), build,
inventory (1,294 declarations / 453 tests; regex), all existing scoped oracles,
generated parameter programs, generated lexer contracts and Alys. Relevant
upstream parser/Output RSpec passes 206 examples with mise Ruby 4.0.10. Reference
and shard pins are unchanged; no regex-automata runtime allocation issue surfaced.

Following feature (now complete): [quoted aliases and tag paths](lexer-strings-tags.md), then remaining
frontend/Rule contracts and state/output work in the upgrade plan's order.
