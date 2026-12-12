# lrama

> **How to resume:** read [plans/parity.md](plans/parity.md), starting with its
> **Where we are** block and ordered **Next up** list. Run `make lint`,
> `make test`, and `make inventory`; compare failures with the recorded baseline.
> Details: [docs/resuming.md](docs/resuming.md).

Crystal port of [Ruby lrama](https://github.com/ruby/lrama), vendored at `lrama/`
(`v0.8.0-193-g6e5d75d9`, commit `6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

## Commands

```bash
make install   # shards install with isolated global git config
make update    # shards update with isolated global git config
make build     # shards build
make format    # crystal tool format src spec
make lint      # crystal tool format --check src spec; ./bin/ameba src spec
make test      # crystal spec (alias for make spec)
make inventory # validate Ruby manifests and Crystal reference paths
make clean     # remove temp/*, log/*, cache, and generated build artifacts
make help      # additional sample, documentation, and benchmark commands
```

Dependency/toolchain limitations and current gate results live in the plan.
Do not run update targets just to resume work.

## Documentation

- [Resuming work](docs/resuming.md)
- [Architecture](docs/architecture.md)
- [Development](docs/development.md)
- [Coding Guidelines](docs/coding-guidelines.md)
- [Testing](docs/testing.md)
- [PR Workflow](docs/pr-workflow.md)
- [Migration](docs/migration.md)

## Principles and conventions

1. Use Crystal idioms and the standard library while preserving upstream
   behavior.
2. Port upstream tests early; never weaken assertions to claim parity.
3. Track feature order in `plans/parity.md` and symbol state in `plans/inventory/`.
4. Prefer explicit `Lrama::...` namespaces for runtime, grammar, and reporters.
5. Keep `lrama/` and `racc/` reference submodules unchanged during routine work.
6. Keep generated scratch files in `temp/`.

## Parity tooling

The active canonical skill is `${HOME}/.agents/skills/cross-language-crystal-parity`.
`make inventory` calls its installed scripts directly, never copied helpers.
Override `PARITY_SKILL_DIR` for another installation. The curated ledger uses
`regex` discovery; retain that vocabulary until a reviewed manifest/ID migration.

```bash
make inventory-preflight
PORT_PARSER=regex make inventory
```

Check `PARITY_DISCOVERY_BACKEND=regex` in output and `backend` in generated
`plans/inventory/*.metadata.json`. A requested parser is not evidence of the
backend. This gate detects drift and stale references; it does not prove behavior.
The baseline scans all Ruby declarations/tests under `lrama/`, including examples
and documentation code. Initial `missing` rows mean unaudited, not proven absent.

## Session continuity

At the start of every session:

1. Read `plans/parity.md` → **Where we are** for focus, ordered next features,
   area status, and known gate failures. Do not reconstruct progress from history.
2. Skim `git log --oneline -10` and `git status` to confirm the working tree.
3. Verify the installed scripts/parser with `make inventory-preflight`, then run
   `make lint`, `make test`, and `make inventory` before changes.

Refresh the plan after each feature. Per-symbol decisions belong in
`plans/inventory/ruby_port_inventory.tsv`; feature-sized work belongs in the plan.
Plan remaining work as coherent feature phases with shared integration and exit
criteria. Component fixes, message changes and helper audits are internal tasks;
continue until the active phase's capability and acceptance checks are complete.
Intermediate progress commits do not close a phase or advance the phase queue.
Keep its `# baseline=` pin current. Rebase the ledger on an upstream bump;
retain release history separately rather than appending different baselines.
Keep `plans/parity.md` within 200 lines / 16,000 UTF-8 bytes: current status,
ordered next steps, and links.
Move detailed features, audits, and completed-work writeups into
`plans/parity/<area>.md` before they make the main plan large. Mark each linked
plan active or complete and name the active and next areas in the main plan.
Read only the active linked plan and supporting evidence needed for the task;
do not preload every linked file.

## Definition of done

A ported feature is complete only when:

1. Its API and behavior are implemented.
2. Upstream tests or equivalent characterization specs exist and pass.
3. `make lint`, `make test`, and `make inventory` pass.
4. Inventory rows have accurate status and existing `crystal_refs` evidence.
5. `plans/parity.md` and its **Where we are** block reflect the completed work.
6. Intentional divergences and their rationale are documented in the plan.
7. The feature, tests, inventory, and plan are committed together before the next
   feature starts.

## Commits and session completion

Use the established `<type>(<scope>): <description>` convention (types: feat,
fix, docs, refactor, test, chore, perf). For porting features, include bullets for
behavior, changed files, divergences, gate results, and the upstream pin
`ruby/lrama v0.8.0-193-g6e5d75d9 (6e5d75d9679195e0973e87b7d0736da0dfb6549c)`.

Before ending, record remaining work and gate failures in the plan, review the
scoped diff, commit completed work, then `git pull --rebase` and `git push`.
Verify `git status` is up to date; report any blocked sync explicitly.
