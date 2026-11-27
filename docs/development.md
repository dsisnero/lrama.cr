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

## Upstream references and parity tracking

The primary reference is [ruby/lrama](https://github.com/ruby/lrama), checked
out at `lrama/`: `v0.7.1-11-gb5eba1e`, commit
`b5eba1e35c19ad0911b486fe31acf16f4217b7da`. `racc/` is a secondary reference.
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
and `make inventory-preflight`. `make inventory` checks existing manifests;
it never refreshes them. Override `PARITY_SKILL_DIR` when the installed
cross-language parity skill lives elsewhere. The ledger uses `PORT_PARSER=regex`.
For an intentional upstream refresh, use the installed skill's
`scripts/ensure_parity_plan.sh . lrama ruby regex 1`, review source/test
manifest diffs, and reconcile the curated port inventory separately.

Keep scratch files under `temp/`. `make format` and `make lint` target `src/`
and `spec/`; API documentation uses `src/lrama.cr`. `make clean` removes
`temp/*` along with the other build artifacts listed in the Makefile.
