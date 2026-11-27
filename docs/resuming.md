# Resuming work

## 1. Read where we are

Start with [the parity plan](../plans/parity.md) → **Where we are** for focus,
ordered next features, area status, and known gate failures. It is the current
state; the [original roadmap](../plan.md) supplies detailed feature descriptions.

Use [the symbol ledger](../plans/inventory/ruby_port_inventory.tsv) for individual
parity decisions. Its initial `missing` rows are unaudited discovery results.
Validate it before relying on it:

```bash
make inventory
awk -F '\t' '!/^#/ && NF {print $3}' \
  plans/inventory/ruby_port_inventory.tsv | sort | uniq -c
```

## 2. Confirm the working tree

```bash
git log --oneline -10
git status
```

Identify existing local changes and preserve them. Do not mix unrelated work
into a feature commit.

## 3. Check the baseline

```bash
make lint
make test
make inventory-preflight
PORT_PARSER=regex make inventory
```

The Makefile invokes the canonical installed skill at
`${HOME}/.agents/skills/cross-language-crystal-parity`. Override
`PARITY_SKILL_DIR` if necessary; inspect the target before diagnosing discovery.
Require `PARITY_DISCOVERY_BACKEND=regex` and matching `backend` values in
`plans/inventory/*.metadata.json`. Keep regex vocabulary until a reviewed ID
migration. `make inventory` only checks; intentional manifest refresh commands
are in [Development](development.md).

Compare failures with the plan's recorded baseline. Resolve new regressions
before proceeding and do not claim a feature complete while gates fail.

## 4. Pick the next feature

Follow **Next up** in the plan. Read the pinned `lrama/` implementation and
nearest upstream specs, add characterization tests, then implement the behavior.
Use the [entrypoint's definition of done](../AGENTS.md#definition-of-done) and
commit guidance. Update inventory evidence and refresh the plan before committing.
If the plan is split, follow its links to the active area and next phase.
