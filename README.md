<p align="center">
  <strong>Crystal parser generator</strong><br>
  Generate native Crystal parsers from grammar files.
</p>

<p align="center">
  <a href="docs/architecture.md">Architecture</a> &middot;
  <a href="docs/development.md">Development</a> &middot;
  <a href="docs/coding-guidelines.md">Guidelines</a> &middot;
  <a href="docs/testing.md">Testing</a> &middot;
  <a href="docs/pr-workflow.md">PR Workflow</a>
</p>

---

Like a lathe shaping raw metal into precise gears, `lrama` turns grammar rules into deterministic parser machinery. It produces native Crystal output for use in Crystal applications.

---

## Quick Start

```bash
shards install
crystal run src/lrama/main.cr -- --help
crystal spec
```

## Features

- Parses `.y` grammars and builds Crystal-native grammar/state structures.
- Generates Crystal parser output from LR/LALR analysis.
- Includes runtime parser/lexer/location/token components under `Lrama::Runtime`.
- Supports reporting for grammar/rules/terms/states/conflicts.
- Provides fixture and golden-output based spec coverage.

## Status

The Crystal port implements the grammar frontend, LALR/IELR state analysis,
conflict/counterexample diagnostics, linked diagrams, CLI/option lifecycle,
reporters/tracers, Crystal code generation and the generated parser runtime.
Independent review reran the unchanged upstream RSpec suite (803 examples).
After repairing two CLI argument regressions, both native spec frontends pass
1,620 examples; historical full integration/sample results remain archived.
All 1,982 ledger occurrences are reviewed; explicit native boundaries (C/Crystal
generated text, optional Ruby profile gems, C templates/header output, Ruby-only
internal parser/context helpers and deferred resolver lookup re-audit) are
recorded in [full acceptance](plans/parity/full-acceptance-closeout.md) and
[residual API boundaries](plans/parity/residual-api-boundaries.md).
Reviewed classifications include 1,449 partial rows and do not establish
whole-port equivalence. [Current evidence and next review](plans/parity/cli-argument-regressions.md)
qualify the delivered scope.

## Development

Requirements:

- Crystal 1.19.1+
- Ameba (dev dependency)

Useful commands:

```bash
make format
make lint
make test
```

See [Development Guide](docs/development.md) for full setup instructions.

## Profiling And Error Recovery

Profiling uses Crystal-native timing and GC stats:

```bash
crystal run src/lrama/main.cr -- --profile=memory sample/calc.y -o sample/calc_parser.cr
```

This prints lines like `profile.time total=...` and `profile.memory.*` deltas to STDERR.
For call-stack profiling, use an external profiler and enable the flag for a hint:

```bash
crystal run src/lrama/main.cr -- --profile=call-stack sample/calc.y -o sample/calc_parser.cr
```

Error recovery is controlled at codegen time:

```bash
crystal run src/lrama/main.cr -- -e sample/calc.y -o sample/calc_parser.cr
```

Optional Logos grammar and generated lexer backends are described in the
[Development Guide](docs/development.md#optional-logos-lexer-backends).

Generated parsers also offer `parse_result(lexer)`, which returns the semantic
value, status and diagnostics together. See [using parser results](docs/parse-results.md)
for typed values, recovery and diagnostic snapshots across parser reuse.

## Lexer Tuning

By default the generated lexer uses fast tables and a byte-slice loop. For very large DFAs, you can opt into more compact tables or a keyword trie:

```bash
crystal run src/lrama/main.cr -- -Dlexer.row_dedup=true sample/calc.y -o sample/calc_parser.cr
crystal run src/lrama/main.cr -- -Dlexer.keyword_trie=true sample/calc.y -o sample/calc_parser.cr
```

These settings trade a bit of speed for memory savings on large lexers.

For quick comparisons, use the microbench harness:

```bash
crystal run --release bench/bench.cr
LRAMA_BENCH_GRAMMAR=path/to/grammar.y crystal run --release bench/bench.cr
```

## Grammar Diagrams

`bin/lrama --diagram=grammar.html -o parser.cr grammar.y` writes linked SVG
railroad diagrams with rule navigation and reverse references. `--diagram`
uses `diagram.html`. Synthetic midrule action rules are hidden, and genuine
empty rules retain their rails. The page works without JavaScript.

The library exposes `Diagram#linked_sections`; native SVG layout and section
records have [documented boundaries](plans/parity/linked-diagrams.md).

## Layout

- `src/` - Crystal implementation
- `spec/` - Crystal specs and fixtures
- `docs/` - Architecture and workflow documentation

Programmatic token metadata may have a nil `location`/`loc`, including `Empty.new` and
synthetic action-reference tags. Use `location!` when a real source occurrence is required.
Integer token construction and lexing expose numeric `s_value` data; the native
String/value adapter remains available. [Migration details](docs/migration.md#integer-valued-tokens).

## Documentation

| Document | Purpose |
|----------|---------|
| [Resuming work](docs/resuming.md) | Session checklist and parity gates |
| [Architecture](docs/architecture.md) | System design and data flow |
| [Development](docs/development.md) | Setup and daily workflow |
| [Coding Guidelines](docs/coding-guidelines.md) | Code style and conventions |
| [Testing](docs/testing.md) | Test commands and patterns |
| [PR Workflow](docs/pr-workflow.md) | Commits, PRs, and review process |
| [Migration](docs/migration.md) | Ruby-to-Crystal migration guidance |
| [Crystal grammar DSL](docs/crystal-grammar.md) | Research, proposed `.crg` syntax, and implementation plan |

## Contributing

1. Create an issue: `/forge-create-issue`
2. Implement: `/forge-implement-issue <number>`
3. Self-review: `/forge-reflect-pr`
4. Address feedback: `/forge-address-pr-feedback`
5. Update changelog: `/forge-update-changelog`

## Examples

- `examples/sql.y` - SQL SELECT grammar using the lexer DSL and Crystal runtime.
- `examples/minilang.crg` - Crystal-native `.crg` expression/statement example with typed AST values, params, combinators and locations.
- `examples/ical.crg` - RFC 5545 iCalendar parser in `.crg` format showcasing typed AST values, locations, constructor params, hooks, parameterized rules, alternative precedence, IELR analysis, custom error repairs and `-e` recovery. Run `examples/ical_parser` on `examples/ical_input.ics` (and `examples/ical_invalid.ics` for recovery).
