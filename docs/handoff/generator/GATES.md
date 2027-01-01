# Shared gates and safe inventory work

Run Crystal builds sequentially. Set `TMPDIR` and `CRYSTAL_CACHE_DIR` as in
[START_HERE](START_HERE.md); this avoids sandbox linker temporary-file errors.
A compiler/setup failure is not behavioral Red.

After focused and expanded phase checks:

```sh
make lint
make test
make spec-crg
make spec-logos
bash spec/integration/crystal_generator_features.sh
bash spec/integration/parameterized_contracts.sh
make spec-cli-lifecycle
```

Add phase-specific report/runtime checks. Preserve assertions. Fixed opt-in seeds
must be promoted into normal suites before the phase closes. `make spec-crg`
already requires C1's sixteen-configuration matrix; do not detach that regression.

## Inventory: preserve the old store/stash

The shared ignored `plans/project` store belongs to preserved/stashed main work.
After main synchronization it differs from the committed export; that mismatch
and the earlier missing-reference failure are preserved historical state. Do not
delete, reset or overwrite it. This branch now selects its own ignored
`plans/ergonomics/project` in `porting.json`, with adjacent receipts; root
`make inventory` checks that active ledger and passes. [Repair evidence](../../receipts/inventory-store-isolation/README.md)
records configured bootstrap, drift rejection and preservation of the old stores.

For independent validation after committing, use a fresh local branch clone
with its own SQLite store:

```sh
# Use a fresh destination if this one already exists.
git clone --shared --no-hardlinks --branch "$(git branch --show-current)" . temp/correctness-clean
git clone --shared --no-hardlinks lrama temp/correctness-clean/lrama
git clone --shared --no-hardlinks racc temp/correctness-clean/racc
export PORTING_BIN=/Users/dominic/.codex/worktrees/ruby-discovery/porting/bin/porting
export PORTING_GRAMMAR_DIR=/Users/dominic/.cache/porting/v0.1.3/darwin-aarch64/grammars
make -C temp/correctness-clean inventory-preflight inventory
```

All 1,982 rows should audit, with the known 17 source provider warnings. If tools
or host paths differ, follow `docs/porting.md`; never bypass binary/grammar hashes
or reference/export equality. Imported ported decisions stay historical until
reverified; native extensions do not justify inventing Ruby parity claims.

For partial-row metadata changes, use a real isolated Porting store, revision-
checked updates and export through Porting. Never hand-edit exported statuses.
New ported decisions need real verify/complete. Read only relevant ledger rows;
do not preload the whole manifest into a small context.

Before closure: validate documents/links, review the scoped diff, commit tests,
implementation, evidence and next task, then pull/rebase, push and check clean
synchronization. Report actual blockers rather than claiming a root gate passed
when only an isolated gate was run. Read-only plans/test preparation do not
manufacture a behavioral Green for the unresolved production bugs.
