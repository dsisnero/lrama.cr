# Parity plan — lrama.cr

## Where we are

- **Current focus:** RHS nodes and current action/Binding APIs are integrated.
  Parameterized and inline expansion retain wrapper metadata and source locations;
  [all current action/declaration observations agree](parity/grammar-nodes-actions.md).
- **Next up:**
  1. Replace the [raw Rule/RuleBuilder token boundary](parity/rule-lowering.md)
     with Symbol::Id and separate LHS/RHS locations and aliases. Preserve the
     current node model and checked rule-ID adapter.
  2. Continue declaration/parser/resolver parity, then state analysis,
     runtime/codegen and CLI/reporting in the upgrade plan's order.
  3. Repair native Ruby discovery/reconciliation before a separate parser migration.
- **Status by area:**
  - Tooling: regex inventory rebased; Alys fork and regex-automata allocation fix
    remain installed. Codespan stays pinned around undeclared `uniwidth`.
  - Grammar frontend: Reference source is unchanged; four rows retain ported
    evidence. Precedence and Id/Type contracts have current oracle evidence;
    action binding now returns Node::RuleRhs::Action. Raw Rule lowering, mutable
    builder arrays and broader frontend differences remain explicit in the guide.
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
  - Current ledger: 84 `ported`, 37 `partial`, six `intentional_divergence`,
    and 1,167 `missing` declarations; 1,294 declarations and 453 test rows total.
    Missing means unaudited, not proven absent. These are not completion percentages.
  - Discovery remains regex over all Ruby under the reference checkout, including
    documentation/examples. No parser, scope, or kind-vocabulary migration occurred.
- **Last checkpoints:** `da1ef99` completed Counter bounds after `1e354bb`
  Symbol::Id/Type and `0ed4e77` Precedence. The RHS/action feature commit follows.
  [Rule identity/location lowering](parity/rule-lowering.md) is the next active guide;
  [the upgrade plan](parity/upstream-upgrade.md) owns subsequent area order.
- **Gates (2026-12-01):** `make lint` (139 files), `make test` (162 examples),
  `make inventory` (1,294 declarations / 453 tests; regex), `make build`,
  `make spec-logos`, and `make spec-alys` pass. These native results prove
  regression integrity, not complete parity with the new reference.
  `make spec-precedence` checks ten constructor forms and paired runtime behavior;
  `make spec-identity` compares all 16 identity/Type/location/parser observations.
  `make spec-counter` compares 36 values across nine integer boundary sequences.
  `make spec-actions` compares 26 action observations and the full 23-line
  declaration probe without filtering differences.
  Focused current upstream RuleBuilder RSpec passes 17 examples with mise
  Ruby 4.0.10; last full upstream baseline was 803 passing examples (2026-11-28).
  Reference tests were unchanged. Probe format/lint pass.
- **Known differences:** current paired probes agree completely on their scoped
  observations. This does not sign off the whole frontend: raw Rule/RuleBuilder
  identity/location fields, array freezing, declaration evaluation and broader
  resolver/state behavior remain partial or unaudited. See the active guide.
- **Separate tooling limitations:** cached Chiasmus v0.3.4 emits zero Ruby
  definition facts across 182 files; native discovery drops 195 `interface` rows.
  Empty maps/zero-item completion are unusable signoff evidence. Retain regex.

## Current work and evidence

- **Complete transition:** [audit, rebase, and checks](parity/upstream-upgrade.md).
- **Complete feature:** [current Precedence contract](parity/precedence-current.md).
- **Complete feature:** [Symbol::Id/Type](parity/symbol-id-type.md).
- **Complete feature:** [Counter bounds and integer domain](parity/counter-bounds.md).
- **Complete feature:** [RHS nodes/actions](parity/grammar-nodes-actions.md).
- **Active next area:** [Rule identity/location lowering](parity/rule-lowering.md).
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
