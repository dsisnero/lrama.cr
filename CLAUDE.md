# lrama

> **Branch note:** `plans/parity.md` is canonical current status and ordered
> **Next up** on each branch. `main` tracks vendor parity; `feat/crystal-generator-core`
> maintains the accepted native generator; `feat/crystal-generator-ergonomics`
> adds conveniences on top. Follow [branch boundaries](docs/branch-policy.md).
> Read only the active [handoff packet](docs/handoff/generator/START_HERE.md).
> New ergonomics must not enter core as a side effect of shared correctness work.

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
make inventory # audit SQLite ledger, source pin and reference paths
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

The canonical skill is `${HOME}/.agents/skills/porting-parity`.
Porting owns discovery, SQLite state, audit, reconciliation and completion.
The ignored live ledger is selected by `porting.json` (this branch:
`plans/ergonomics/project/`); preserve the older `plans/project/` store and stash.
`plans/inventory/ruby_baseline.json` is its committed seed/export. `make inventory` bootstraps only absent stores and
checks full discovery, clean pinned vendor files, references and export equality.

Configure the tested binary/grammar environment from [docs/porting.md](docs/porting.md),
then run:

```bash
make inventory-preflight
make inventory
```

Use `ruby scripts/porting.rb <command> --request temp/request.json` for evidence
and revision-checked mutations; export through Porting before committing. New
`ported` decisions require `verify` and `complete`. Imported claims remain
historical until reverified. Ruby discovery is source-only; structural audit
and native regression tests do not prove behavior. Missing rows mean unaudited.

Original regex TSVs, IDs and provenance remain unchanged migration history.
`make inventory-legacy` uses the installed cross-language skill scripts for
historical checks (`PARITY_SKILL_DIR` selects that installation). Never refresh
those TSVs or make new decisions there. No copied discovery/policy engine exists.

## Session continuity

At the start of every session:

1. Read `plans/parity.md` → **Where we are** for focus, ordered next features,
   area status, and known gate failures. Do not reconstruct progress from history.
2. Skim `git log --oneline -10` and `git status` to confirm the working tree.
3. Verify the installed binary/grammars with `make inventory-preflight`, then run
   `make lint`, `make test`, and `make inventory` before changes.

Refresh the plan after each feature. Per-symbol decisions belong in
the SQLite store and its JSON export; feature-sized work belongs in the plan.
Plan remaining work as coherent feature phases with shared integration and exit
criteria. Component fixes, message changes and helper audits are internal tasks;
continue until the active phase's capability and acceptance checks are complete.
Intermediate progress commits do not close a phase or advance the phase queue.
Keep the manifest baseline pin current. Migrate the ledger on an upstream bump;
retain release history separately rather than appending different baselines.
Keep `plans/parity.md` within 200 lines / 16,000 UTF-8 bytes: current status,
ordered next steps, and links.
Move detailed features, audits, and completed-work writeups into
`plans/parity/<area>.md` before they make the main plan large. Mark each linked
plan active or complete and name the active and next areas in the main plan.
Read only the active linked plan and supporting evidence needed for the task;
do not preload every linked file.

## Required feature loop

Follow this sequence for every behavior phase:

1. **Next:** keep a concrete ordered `Next up` in `plans/parity.md`, linked to a
   queued/active phase with the first actionable task, expected failing contract,
   source evidence, integration scope and observable exit checks. Avoid vague
   entries such as "continue parity" or "audit more helpers".
2. **Red:** add or port a focused regression/characterization test before changing
   behavior. Run it and confirm it fails for the intended contract, not a tool or
   environment failure. Record the command and failure in the phase evidence.
3. **Green:** implement the behavior, rerun the focused test and complete the
   phase's integration checks. Refactor only while keeping assertions intact.
4. **Gates and parity:** run `make lint`, `make test`, `make inventory` and the
   relevant frontend/generated-runtime checks. Update reviewed ledger evidence,
   native boundaries, gate results and the main plan's `Where we are`/`Next up`.
5. **Commit:** review the scoped diff and commit implementation, tests, parity
   evidence and the refreshed next steps together; then pull/rebase, push and
   verify clean synchronization before starting the next feature.

Do not close a phase at Green alone or leave the next session to reconstruct its
next task. For documentation-only changes, validate the documents and applicable
gates; do not invent behavioral tests to manufacture a Red result.

## Definition of done

A ported feature is complete only when:

1. Its API and behavior are implemented.
2. Upstream tests or equivalent characterization specs have recorded Red/Green
   evidence and pass.
3. `make lint`, `make test`, and `make inventory` pass.
4. Inventory rows have accurate status and existing implementation/test/documentation references.
5. `plans/parity.md`, **Where we are**, and actionable ordered **Next up** reflect
   the completed work and the next phase.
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
