# Development

## Prerequisites

- Crystal `>= 1.9.0` (from `shard.yml`)
- Shards package manager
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
- `ameba --fix src spec` - Auto-fix lint issues when possible.
- `ameba src spec` - Run linter checks.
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
