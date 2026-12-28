# Development

## Prerequisites

- Crystal `>= 1.19.1` (from `shard.yml`)
- Shards package manager
- GMP library (`libgmp`), used by Crystal's standard `big` library for Counter
  values beyond Int32
- Ruby (for Ruby sample parser generation targets)
- C toolchain (`cc`) for building Ruby-generated C samples
- `hyperfine` (only for `make run_benchmark`)

## Setup

1. Install dependencies:

   ```bash
   shards install
   ```

2. Verify the CLI runs:

   ```bash
   crystal run src/lrama/main.cr -- --help
   ```

3. Run specs:

   ```bash
   crystal spec
   ```

## Grammar diagnostics

Use `-W` when generating a parser to warn when a production mixes positional
references (`$1`, `@1`, `$:1`) with named references (`$left`, `@left`, `$:left`).
Actions within the same production, including midrule actions, share one warning.
Named LHS aliases count as named references; special LHS forms such as `$$` do
not. Implicit-empty warnings also use `-W` and include the original LHS name,
location and source highlight; explicit `%empty` suppresses that warning.
Token redeclaration warnings remain enabled independently of `-W`.
Run `make spec-diagnostics` for full component/dispatcher and CLI comparisons,
including flags, validation failures and combined-warning generated executions.
It prefers installed mise Ruby when available; set `RUBY` to select another Ruby
with working dependencies. Individual warning targets remain regression evidence.

CLI `-D NAME=VALUE` / `--define=NAME=VALUE` and `--locations` seed the grammar;
source `%define` directives override these defaults. `%expect` validation failures
leave existing parser output intact and suppress the later warning pass. Template
rendering also completes before replacing an existing output file. Source C and
native Crystal output syntax differ; diagnostic status, streams and generation behavior are
compared directly for supported workflows.

## CLI define and input lifecycle

`-D NAME=VALUE` / `--define=NAME=VALUE` splits once at the first equals sign;
bare definitions remain nil, explicit trailing `=` is empty, and commas/equal
signs/Unicode stay literal. Repeated keys keep their first insertion position
while taking the last value. Grammar `%define` directives mutate the same
canonical nullable define hash as the supplied options. `%define lr.type`
overrides CLI `lr.type`; a literal comma value such as
`--define=lr.type=ielr,custom=value` is not IELR.

Fresh option parsing starts on `STDIN`; reusing an `OptionParser` retains its
options/report/trace/profile state and the prior input stream when named-STDIN
mode is selected. File inputs stay open for the caller until read and closed;
the CLI closes files but not `STDIN`. Explicit `--header=` and `--diagram=`
preserve empty filenames, while omitted optional arguments follow the source
derivation/reuse rules. Header/report defaults replace the last extension
including trailing-dot and multi-dot basenames.

Run `make spec-cli-lifecycle` for complete option/lifecycle snapshots, source/
native boundaries, CLI workflows, table projections and generated LALR/IELR
execution across both grammar frontends and generated lexer backends. Help/
version/error/debug/header/custom-skeleton/profile and native `--cst` surfaces
remain explicit language boundaries.

## Generated parser names

Crystal output derives a PascalCase class name from the output basename:
`ordinary_parser.cr` gives `OrdinaryParser`; `42-parser.cr` gives `Parser42Parser`;
an empty/punctuation-only stem gives `Parser`. Names colliding with the generated
runtime or optional lexer namespace receive the same prefix: `int32.cr` gives
`ParserInt32`, `string.cr` gives `ParserString`, and `j_s_o_n.cr` gives `ParserJSON`.
This policy is stable across both grammar frontends and generated lexer backends.
Simple declared semantic types also protect the parser and emitted companion
names. For example, `ast_node.cr` with `%type <AstNode>` selects `ParserAstNode`.
Further collisions add further `Parser` prefixes. `Lexer` and `LogosToken`
companions participate only with lexer rules; the policy stays stable across backend
flags. Use the selected name in consumer code. Undeclared constants introduced
only by your own prologue remain your responsibility; this policy does not analyze
arbitrary Crystal code. `make spec-command-class-names` checks the reserved namespace and executes
all maintained naming cases with typed consumers.

## CLI command and reporter/tracer APIs

`Lrama::Command.new(argv[, stdout, stderr])` exposes the source-shaped workflow
methods and `run` returns nil on success; `Lrama::CLI.run` parses options then
delegates to it. Invalid options still print the option error plus native help
from the CLI boundary; grammar/conflict/render errors propagate from Command
without replacing existing output, and header output remains explicitly
unsupported for Crystal output.

`Lrama::Logger` writes exact helper prefixes and returns the caller-owned IO.
`Lrama::Reporter` and `Lrama::Tracer` accept source-style keyword options as well
as the existing positional Hash adapter; `Reporter#report` and
`Reporter::States#report` return the reported state array. `Lrama::Tracer`
composes the public `Actions`, `Rules`, `OnlyExplicitRules`, `Closure` and
`State` classes; `only_explicit` follows source while the native CLI
`only_explicit_rules` alias remains a documented extension. Optional
`Reporter::Profile` Ruby gems are replaced by native `Profiler.run`/GC summaries
(intentional divergence), and timing output remains wall-clock nondeterministic.
Run `make spec-cli-report` for the 70 paired observations and explicit boundaries.

## Generated runtime execution

Default semantic actions forward the first RHS value. Use native Crystal types
in explicit tags such as `$<Int32>1`. Declarations also accept native Crystal type
syntax: `%token NAME : String`, `%type component : IcalComponent`, and composite
types such as `%type items : Array(IcalComponent)` or `%type maybe : String?`.
Action references infer declared symbol tags for Crystal types: non-nullable symbols
use `.as(T)` and nullable symbols use `.as?(T)`, while explicit `$<T>n` tags still
override inference. Runtime::Value retains its primitive union for existing parsers.
Declared nonprimitive types such as `%type <AstNode>` or `%type items : Array(AstNode)`
add object/struct/composite types to a per-parser semantic channel. `Parser#result`
exposes the accepted start-symbol value, is typed from the start symbol's tag when
available, and resets at the start of each parse.

Generated `.crg` files always include their runtime require automatically (the
CLI resolves the path relative to the output file; direct generation uses
`lrama/runtime`). `.y` grammars and explicit overrides can set
`%define native.require "lrama/runtime"` (or an empty value to disable it).
Unmatched lexer bytes raise by default
for compatibility; `%define lexer.error_token true` instead emits an error token
with locations so parser diagnostics and `-e` recovery can handle lexical errors. The generated
`ParserNameSemanticTypes` module exposes Value, Token and Lexer aliases; this
module name is reserved for generated code. Namespace-local type aliases work.
Generated lexers retain their converters; manual object-valued lexers implement
Runtime::TypedLexer(ParserNameSemanticTypes::Value) and return its typed Token.
Typed tokens preserve object identity, nullable values and locations. Primitive
parsers continue to use Runtime::Parser/Token/Lexer unchanged.
Run `make spec-semantic-values` for the C/Crystal object-value execution matrix
and actual CLI generation of the [AST example](../spec/fixtures/semantic_values/ast.y).
Midrule actions address the original production, including positional/named values
and supported left context. Ordinary false values and names containing predicate
are semantic values, not automatically inferred guards.

Enable `%locations` or `--locations` for generated token/EOF locations and `@n` /
`@$` action references. Native generated lexers use one-based Unicode scalar
columns and exclusive endpoints. An empty reduction uses the previous endpoint;
initial actions may override the initial location, and `@$` changes propagate.

Parser diagnostics are Codespan diagnostics with primary labels attached to the
offending token. Generated lexers expose `diagnostic_source` and attach byte
ranges to tokens, so source spans work even without `%locations`; custom lexers
can implement `diagnostic_source` or `source` and provide token byte ranges or
locations. Use `parser.render_diagnostics(file_name, config)` or
`parser.emit_diagnostics(io, file_name, config)` to render rich snippets such as
`<stdin>:line:column` headers and caret labels; the optional Codespan
`Term::Config` controls display style and snippet formatting. Syntax errors
record expected tokens as diagnostic notes while preserving the existing
`.message` strings, and predicate failures label the available lookahead token.
Action/converter code can emit custom diagnostics with
`report_error(message, code:, label:, note:, notes:, token:, location:, byte_range:)`
or `add_diagnostic(severity, message, ...)`; byte ranges are exclusive and
clamped to the diagnostic source, so labels require a lexer source (generated
lexers provide it automatically). Layout tokens accumulate their
matched source in `lexer.layout_text` (and `layout_length`) for the next token
converter/action.

Use `%on_error_reduce NAME ...` in `.y` grammars or repeatable
`on_error_reduce NAME, ...` declarations in `.crg` grammars to select
Menhir-style extra reductions on invalid lookahead. Each declaration is a
priority group (later groups win); after conflict resolution a unique
highest-priority ready reduction becomes that state's error fallback. Unknown
or terminal targets fail validation, and `-W` warns about directives that never
select a reduction. `--report=errors` (alias `--report=list-errors`) writes
`Reachable Error States` with runtime-validated triggering token inputs. The
report declares its LAC/static model and search completeness; shortestness is
certified only when the configuration search exhausts without dropping work.
Budget-limited results explicitly retain unknown states and unproved minimality.
See [the witness contract](error-witnesses.md). It is opt-in and not part of
`--report=all`.

The five `%after-shift`, `%before-reduce`, `%after-reduce`,
`%after-shift-error-token` and `%after-pop-stack` hooks call the declared native
function with all parse parameters; reduction/pop callbacks receive length first.
Initial action, prologue and epilogue code use native Crystal syntax. Parser reuse
clears diagnostics/error state; fail-fast errors still report through the callback.
Repair simulation drains default reductions after each simulated shift, matching
the source insertion path. Object-valued `%error-token` initializers use the same
semantic channel as normal tokens; compared fixtures include EOF insertion.
Broader insertion heuristics remain scoped separately from the compared panic paths.
Run `make spec-runtime-execution` for the complete execution/backend matrix and
source-generated hook-trace comparisons. See the phase evidence for exclusions.

## Alys development dependency

Alys is pinned to the macOS compatibility commit
[`f614736`](https://github.com/dsisnero/alys/commit/f614736f127f807e94f6df375f9b411c67da3f91)
in [dsisnero/alys](https://github.com/dsisnero/alys), a fork of
[refi64/alys](https://git.sr.ht/~refi64/alys). Development profiling requires
Crystal 1.22.3 or newer; the application's runtime minimum remains unchanged.
Normal `make install` now builds and installs `bin/alys_converter` on macOS.

Run `make spec-alys` to trace a real grammar parse, preparation, validation, and
state computation, then validate JSON, pprof, and folded-stack converter output.
This integration check also requires Python 3. It writes scratch artifacts to
`temp/alys-integration/`. The application does not load the profiler by default;
the example entrypoint is `scripts/audit/alys_smoke.cr`. Configure Alys and enable
tracing before starting workers.

The [patch record](patches/alys-macos.md) describes the upstream reproduction,
fixes, fork tests, platform coverage, and a submission draft. No upstream PR has
been submitted. Do not restore the original v0.2.0 source without addressing its
macOS postinstall and current-Crystal compatibility failures.

## Daily Workflow

1. Implement under `src/lrama/**`.
2. Add or update specs in `spec/**`.
3. Run formatting and lint checks.
4. Run full spec suite.
5. Optionally compare sample outputs with `make samples-all`.

## Available Commands

- `shards build` - Build project targets from `shard.yml`.
- `shards install` - Install shard dependencies.
- `shards update` - Update shard dependencies.
- `crystal spec` - Run Crystal specs.
- `crystal tool format src spec` - Format source/spec files.
- `crystal tool format --check src spec` - Check formatting only.
- `./bin/ameba --fix src spec` - Auto-fix lint issues when possible.
- `./bin/ameba src spec` - Run linter checks.
- `make build` - Build via shards.
- `make install` - Install dependencies with isolated git config.
- `make update` - Update dependencies with isolated git config.
- `make spec` - Run specs.
- `make spec-all` - Run all specs (currently same as `make spec`).
- `make format` - Format Crystal files.
- `make docs` - Generate Crystal API docs.
- `make build-examples` - Build Crystal example binaries.
- `make samples-crystal` - Generate/build/run Crystal sample parsers.
- `make samples-ruby` - Generate/build/run Ruby C sample parsers.
- `make samples-all` - Run both sample suites.
- `make run_benchmark` - Build benchmark binaries and run `hyperfine`.
- `make benchmark` - Run benchmark harness under `benchmarks/benchmark.cr`.
- `make run-example EXAMPLE=<name>` - Run one example source file.
- `make clean` - Remove temp/cache/build artifacts.
- `make help` - Print Makefile target help.

## Upstream references and parity tracking

The primary reference is [ruby/lrama](https://github.com/ruby/lrama), checked
out at `lrama/`: `v0.8.0-193-g6e5d75d9`, commit
`6e5d75d9679195e0973e87b7d0736da0dfb6549c`. `racc/` is a secondary reference.
Keep these submodules unchanged during routine feature work. The explicit
`make update_lrama`, `make update_racc`, and `make update_submodules` targets
advance reference checkouts; they are not daily setup commands. An upstream
bump requires a reviewed inventory rebase.

Start multi-session work with [Resuming work](resuming.md). The curated
[parity plan](../plans/parity.md) owns current status and feature order;
[the original roadmap](../plan.md) retains detailed feature descriptions.
The new inventory is an unaudited discovery baseline, not a measure of
implemented behavior. See the plan before interpreting `missing` rows.

Additional quality targets are `make lint`, `make test`, `make inventory`,
and `make inventory-preflight`. [The SQLite workflow](porting.md) documents the
verified toolchain, bootstrap, export and evidence commands. `make inventory`
checks the live store against its committed seed and source; it never resets
existing decisions. Historical regex TSVs remain frozen migration provenance.
An upstream refresh needs a reviewed Porting baseline/migration and re-verification.

Keep scratch files under `temp/`. `make format` and `make lint` target `src/`
and `spec/`; API documentation uses `src/lrama.cr`. `make clean` removes
`temp/*` along with the other build artifacts listed in the Makefile.

## Optional Logos lexer backends

The Logos shard tracks `main` and is locked to
`42318eeb4a3c52da185ac5adbfb8a7ee1aa230cd`, with
regex-automata 0.2.1 plus the allocation fix at
`f9503880537e50b90b57148f15268c1f90faae39`, and regex-syntax 0.5.0.
Shards resolves these dependencies under `lib/`; custom `CRYSTAL_PATH` entries
are unnecessary. The Logos dependency requires Crystal 1.19.1 or newer.

The tracked `shard.override.yml` selects the untagged regex-automata fix because
Logos' wildcard release constraint otherwise resolves to the older v0.2.1 tag.
Shards supports this through its
[dependency override mechanism](https://crystal-lang.org/reference/1.21/man/shards/index.html#fixing-dependency-version-conflicts).
Keep the override with `shard.lock`; remove it only after a compatible release
contains the fix and the full gates pass with that release. This changes runtime
DFA construction, not Crystal compiler/macro allocation.

Codespan stays pinned at `e6f6b831e4db37ddc175bcbe52f0b9420f72c93a`.
The attempted update to `c5006bf` failed host compilation because its renderer
requires `uniwidth` but the shard does not declare that runtime dependency.
Revisit the pin after the upstream dependency metadata is repaired.

The two compile flags select independent integrations:

```bash
# Use Logos while reading grammar files.
crystal run -Duse_logos_lexer src/lrama/main.cr -- samples/sql.y -o temp/sql.cr

# Use Logos in a generated parser's lexer.
crystal build -Duse_logos_generated_lexer temp/sql.cr -o temp/sql

# Test both integrations, including generated-source compilation.
make spec-logos
```

The grammar frontend reuses one Logos cursor over the original source and
synchronizes byte offsets with StringScanner's character-based positions when
switching between grammar tokens and user code.

Generated lexers preserve longest-match selection and Lrama's earlier-rule
precedence for equal-length matches, including skip rules. Logos-backed generated
lexers currently support only `INITIAL`; a grammar declaring other lexer states
fails compilation with an explanation when the Logos flag is enabled. Compile
without that flag to use the table-driven lexer for stateful grammars.

The default backends remain available. No performance improvement is asserted
without a separate benchmark. `make run_benchmark_sql_logos` compares generated
SQL parser runtimes using normal shard resolution.

## Project-local lint tooling

Ameba is constrained to `~> 1.7.0` for the current compiler API. `make lint`
builds `bin/ameba` from the locked dependency when needed, then checks formatting
and runs that executable. It does not depend on the Ameba version on `PATH`.
Use `make bin/ameba` to build the tool without running lint.

## Crystal grammar files (`.crg`)

On `feat/crystal-idiomatic-generator`, the CLI detects `.crg` files by extension
and lowers them into the existing grammar/state/table/generator pipeline:

```bash
crystal run src/lrama/main.cr -- temp/grammar.crg -o temp/parser.cr
```

`.crg` grammars use `grammar Name ... end`, typed `tokens do` blocks (regex/
literal patterns, skip/layout, converter blocks, keywords), `precedence do`,
`params do`, `hooks do`, `initial do`, typed `rule name : Type` alternatives,
named bindings (`name: symbol`), EBNF (`?`, `*`, `+`, groups, built-in list
combinators), single-line `=>` actions, multi-statement `<<< ... >>>` fences,
`@span`/`@name` locations, and `@[inline]`/`@[precedence(:x)]` annotations.
See [Crystal grammar DSL](crystal-grammar.md) for the full proposal and
`docs/crystal-generator.md` for current implementation status and remaining
Phase 1 gaps. `make spec-crg` compiles and executes generated `.crg` parsers on
both default and Logos lexer backends.

## Generated Crystal parameters

Use native `name : Type` declarations. Every block is emitted in source order:

```text
%param {context : Array(Int32)}
%parse-param {factor : Int32} {bias : Int32}
%lex-param {prefix : String}
```

The parser constructor takes `(context, factor, bias, debug = false)`; the
generated lexer takes `(input, context, prefix)`. Each parameter has a getter.
Common `%param` values are supplied to both constructors; passing the same Array
retains shared identity. Empty blocks are ignored. Duplicate names, keywords and
reserved runtime-field names (including parser `debug` and lexer `input`) fail
during generation. Type resolution remains the Crystal compiler's job.

`make spec-params` compares ordered declaration payloads with Ruby, then compiles
and executes zero/single/plural/common/empty fixtures with both generated lexer
backends. This is the native Crystal output contract; C declarator syntax and
C signatures remain outside this output target.

## Analysis reports and traces

Use `--report=ielr` to inspect split-core incoming transitions, lookahead differences
and dominant contributions; `--report=all` includes it with detailed state reports.
`--report-file=PATH` chooses the file; otherwise a selected report uses the grammar
path with its last extension replaced by `.output`. Repeated report selections
accumulate in order and `--report=none` clears them. An explicit report path with
`none` still receives the core state report, following the pinned source.

`--trace=rules`, `actions`, `closure` and `automaton` write to stderr. Repeated trace
flags keep the last selection. Native `--trace=only-explicit-rules` preserves the
working native filter; the source library calls its corresponding key
`only_explicit`, while the pinned Ruby CLI's alias is ineffective. Native library
Tracer accepts both keys. See [Phase 3 evidence and boundaries](../plans/parity/analysis-reports.md).

## Programmatic rule metadata

A fresh Grammar::Rule preserves nil for `_rhs` (raw symbol IDs) and `rhs`
(resolved symbols). Supply explicit empty arrays for an empty production;
missing metadata is distinct from an empty RHS in equality and public readers.
Constructors and setters retain supplied array identities, including later nil
replacement. Normal lowering initializes raw arrays and resolution initializes
resolved arrays. Native prepared consumers use `_rhs!` and `rhs!`, which raise
checked context errors when metadata is missing; they never manufacture arrays.
Sparse literal, LHS-location and explicitly tagged/positioned action projections
remain lazy and do not require unrelated resolved symbols. Invalid sparse queries
retain documented Ruby NoMethodError versus Crystal checked-error boundaries.

## Counterexample paths

Counterexamples::Example retains missing paths as nil and preserves supplied path
array identities, including explicit empty arrays. A failed shortest-path search
still produces an example with its conflict metadata, matching the source.
Path-item and uncached derivation queries require a real path: missing paths raise
checked context errors; empty paths raise IndexError. Source invalid calls raise
NoMethodError instead. Valid derivations are cached independently and keep their
identity if callers later mutate the shared input path arrays; public path getters
still reflect those mutations. Item queries use stored paths; derivation queries honor overridden public path projections.
Run `make spec-counterexample-contracts` for complete source/native paths, search
maps, derivation trees, reports and invalid-call boundaries, and
`make spec-analysis-reports` for report/CLI/generated-parser acceptance.
