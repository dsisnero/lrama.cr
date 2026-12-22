# Architecture

`lrama` reads `.y` grammar files, analyzes LR/LALR state transitions, and emits Crystal parser source with runtime support under `Lrama::Runtime`.

## Project Structure

```text
src/lrama/
  cli.cr                  # CLI entry delegating to Command
  command.cr              # source-shaped command workflow
  generator/crystal.cr    # Crystal parser code generation from tables
  table_builder.cr        # compressed parser table construction
  grammar*.cr             # Grammar model and parsing pipeline
  states.cr, state/       # LR/LALR state machine construction and conflicts
  runtime/                # Generated parser runtime (parser, lexer, token, location)
  reporter/               # Human-readable conflict/state/rule reports
  warnings/               # Diagnostic warning emitters
spec/
  *_spec.cr               # Crystal spec suites
  fixtures/               # Grammar fixtures and golden outputs
examples/
  *.y                     # Example grammars
samples/
  *.y, *.sql, *_input.txt # Sample grammars and benchmark inputs
lrama/, racc/             # Upstream Ruby references (submodules)
```

## Data Flow

1. CLI (`src/lrama/main.cr`, `src/lrama/cli.cr`, `src/lrama/command.cr`) parses options and loads grammar input.
2. `Lrama::Lexer` tokenizes grammar source and `Lrama::GrammarParser` builds grammar structures.
3. Grammar normalization/analysis resolves bindings, precedence, parameterized rules, and diagnostics.
4. State construction (`Lrama::States` and `src/lrama/state/`) computes parser actions and conflict metadata.
5. `Lrama::Generator::Crystal` emits parser source from grammar and table data.
6. Generated parser executes atop `Lrama::Runtime::Parser`, `Lexer`, `Token`, and `Location`.

## Package/Module Responsibilities

- `Lrama::CLI`, `Lrama::Command`, `Lrama::OptionParser`, `Lrama::Options`: parse command-line flags and execute the generation workflow.
- `Lrama::Grammar*` modules: hold symbols/rules, semantic actions, and directive metadata.
- `Lrama::States` and `Lrama::State::*`: construct automata and resolve shift/reduce or reduce/reduce conflicts.
- `Lrama::Reporter::*`: generate grammar, terms, rules, precedence, state, and conflict reports.
- `Lrama::Warnings::*`: expose compatibility and quality warnings.
- `Lrama::Runtime::*`: runtime interfaces for generated parsers.
