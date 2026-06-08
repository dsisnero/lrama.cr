# lrama

Crystal port of Ruby's `lrama` parser generator.

## Commands

```bash
# Dependencies
shards install
shards update

# Build and run
shards build
crystal run src/lrama/main.cr -- --help
crystal build --release -o bin/lrama src/lrama/main.cr

# Quality
crystal tool format src spec
crystal tool format --check src spec
ameba --fix src spec
ameba src spec
crystal spec

# Makefile workflows
make build
make install
make update
make spec
make spec-all
make format
make docs
make build-examples
make samples-crystal
make samples-ruby
make samples-all
make run_benchmark
make benchmark
make clean
make help
```

## Documentation

| Document | Purpose |
|----------|---------|
| [Architecture](docs/architecture.md) | System design, data flow, and module responsibilities |
| [Development](docs/development.md) | Prerequisites, setup, and daily workflow |
| [Coding Guidelines](docs/coding-guidelines.md) | Crystal style, naming, and error handling conventions |
| [Testing](docs/testing.md) | Spec commands, fixture patterns, and test expectations |
| [PR Workflow](docs/pr-workflow.md) | Commit format, branch naming, and review checklist |
| [Migration](docs/migration.md) | Ruby-to-Crystal migration notes and usage differences |

## Core Principles

1. Use Crystal idioms and the Crystal standard library as much as possible.
2. <!-- TODO: add core principle -->
3. <!-- TODO: add core principle -->

## Commits

Format: `<type>(<scope>): <description>`

Types: feat, fix, docs, refactor, test, chore, perf

Examples:
- `feat(grammar): support parameterized rule expansion in parser generation`
- `fix(runtime): correct location tracking in recoverable parse errors`
- `test(reporter): add golden-output coverage for combined report rendering`

## Crystal Code Gates

```bash
crystal tool format --check src spec
ameba src spec
crystal spec
```

## Conventions

- Prefer explicit module namespaces under `Lrama::...` for runtime, grammar, and reporter code.
- Keep parser behavior parity-oriented with upstream Ruby `lrama` when implementing Crystal-native paths.
- Treat `lrama/` and `racc/` as reference submodules; do not modify them as part of routine feature work.

## Issue Tracking

This project uses `bd` (beads) for issue tracking.

```bash
bd ready
bd show <id>
bd update <id> --status in_progress
bd close <id>
bd sync
```

## Session Completion

Before ending work in this repository:

1. File follow-up issues for any remaining work.
2. Run quality gates for changed Crystal code.
3. Update issue status in `bd`.
4. Sync with remote: `git pull --rebase`, `bd sync`, `git push`, then verify `git status` is up to date.
