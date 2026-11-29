# Parity plan — lrama.cr

## Where we are

- **Current focus:** current Precedence contract is complete. Required keywords,
  symbol-based duplicate validation and warning names now match the new pin.
  [Evidence and remaining limits](parity/precedence-current.md).
- **Next up:**
  1. Implement [Symbol::Id and Type's nullable-tag domain](parity/symbol-id-type.md).
     Start with upstream identity/conversion tests and native token/location callers.
  2. Implement [Counter bounds](parity/counter-bounds.md) after identity integration.
  3. Migrate grammar nodes/actions and re-audit frontend behavior, then state
     analysis, runtime/codegen, and CLI/reporting in the upgrade plan's order.
  4. Repair native Ruby discovery/reconciliation before a separate parser migration.
- **Status by area:**
  - Tooling: regex inventory rebased; Alys fork and regex-automata allocation fix
    remain installed. Codespan stays pinned around undeclared `uniwidth`.
  - Grammar frontend: Reference source is unchanged; four rows retain ported
    evidence. Five unchanged usage methods retain ported evidence. Type and the
    action-binding replacement are partial again because their domains changed.
    Current Precedence constructor is aligned; old optional API specs are archived.
  - State analysis: Set bitmap divergence retained; new `any?`, Digraph, and
    LALR/IELR changes require current-baseline audits.
  - Runtime/codegen: existing Logos paths pass; broader current parity unaudited.
  - CLI/reporters: new warnings/IELR reporting and changed output remain unaudited.
- **Pins and scope:**
  - Current: `ruby/lrama v0.8.0-193-g6e5d75d9`, commit
    `6e5d75d9679195e0973e87b7d0736da0dfb6549c` under `lrama/`.
  - Previous: b5eba1e; [archived ledger/probes](parity/baselines/b5eba1e/README.md).
    Old source/test snapshots are recoverable from host commit `4efdafa`.
  - Delta: 205 commits, 214 changed files. All 43 previously reviewed rows are
    accounted for; five ported claims were downgraded. See
    [per-row decisions and delta reports](parity/upstream-upgrade.md#transition-evidence).
  - Current ledger: ten `ported`, 28 `partial`, six `intentional_divergence`,
    and 1,250 `missing` declarations; 1,294 declarations and 453 test rows total.
    Missing means unaudited, not proven absent. These are not completion percentages.
  - Discovery remains regex over all Ruby under the reference checkout, including
    documentation/examples. No parser, scope, or kind-vocabulary migration occurred.
- **Last checkpoints:** `99926df` completed the vendor transition. The current
  Precedence feature commit follows it. [Symbol::Id/Type](parity/symbol-id-type.md)
  is the next active guide; [the upgrade plan](parity/upstream-upgrade.md) owns
  subsequent area order.
- **Gates (2026-11-28):** `make lint` (137 files), `make test` (141 examples),
  `make inventory` (1,294 declarations / 453 tests; regex), `make build`,
  `make spec-logos`, and `make spec-alys` pass. These native results prove
  regression integrity, not complete parity with the new reference.
  `make spec-precedence` checks ten constructor forms and paired runtime behavior.
  Upstream RSpec passes 803 examples with mise Ruby 4.0.10 and isolated Git
  configuration; no upstream tests were changed. Probe format/lint pass.
- **Known differences:** the current paired probe reports the action API rename
  and Counter overflow. Precedence observations now agree.
  Shared Reference, usage, simple binding renaming, and positive bitmap probes
  agree. Keep incompatible API evidence visible rather than forcing the diff green.
- **Separate tooling limitations:** cached Chiasmus v0.3.4 emits zero Ruby
  definition facts across 182 files; native discovery drops 195 `interface` rows.
  Empty maps/zero-item completion are unusable signoff evidence. Retain regex.

## Current work and evidence

- **Complete transition:** [audit, rebase, and checks](parity/upstream-upgrade.md).
- **Complete feature:** [current Precedence contract](parity/precedence-current.md).
- **Active next area:** [Symbol::Id/Type](parity/symbol-id-type.md).
- **Queued:** [Counter bounds and integer domain](parity/counter-bounds.md).
- **Reports:** [summary](parity/upstream-6e5d75d/summary.json),
  [reviewed rows](parity/upstream-6e5d75d/reviewed-rows.tsv),
  [retired IDs](parity/upstream-6e5d75d/retired-ids.tsv).
- **Profiling/dependencies:** [Alys patch and allocation evidence](../docs/patches/alys-macos.md),
  [dependency pins](../docs/development.md).

## Historical baseline evidence

The following completed/audit pages describe b5eba1e. They remain useful evidence,
but are not current implementation instructions or current class-level signoff:

- [Declaration contracts](parity/declaration-contracts.md).
- [Precedence usage](parity/precedence.md) and
  [old metadata/constructors](parity/precedence-metadata.md).
- [Initial audit](parity/initial-audit.md) and [completed checkpoints](parity/completed.md).
- [Original roadmap](../plan.md), retained as background only.

## Inventory policy and native choices

The [curated ledger](inventory/ruby_port_inventory.tsv) owns current decisions.
Keep one current `# baseline=` pin and the regex `# kinds=` vocabulary in each
manifest. Rebase surviving IDs, preserve evidence separately, and audit changed
claims; never regenerate over the curated ledger. `make inventory` checks scope,
references, drift, and plan size, not behavioral equivalence.

Crystal parser output and `Lrama::Runtime` replace upstream C output. Bitmap
storage intentionally uses `Set(Int32)`; raw integer bitmap arguments and
arbitrary-size native positions are not exposed. Native integer/Struct/API limits
need scoped evidence and explicit decisions before any whole-class parity claim.
Native integer domains, nil-symbol diagnostics and precedence sorting remain gaps;
[the upgrade plan](parity/upstream-upgrade.md) owns their resolution order.
