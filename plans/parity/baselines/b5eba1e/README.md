# Archived baseline — b5eba1e

This is historical evidence for ruby/lrama
`b5eba1e35c19ad0911b486fe31acf16f4217b7da`
(`v0.7.1-11-gb5eba1e`), before the vendor transition to `6e5d75d`.
It is not the current implementation queue or current-baseline parity signoff.

- `ruby_port_inventory.tsv` preserves every old curated row, status, reference,
  and note: 1,059 rows, including 43 reviewed/non-missing rows.
- `declaration-ruby.txt` and `declaration-crystal.txt` preserve the successful old
  contract probes. Their only difference was Counter overflow.
- Source/test discovery snapshots are recoverable from host commit `4efdafa`:
  `git show 4efdafa:plans/inventory/ruby_source_parity.tsv` and
  `git show 4efdafa:plans/inventory/ruby_test_parity.tsv`.
- Old checkpoint gates: 141 Crystal examples, 344 upstream examples, lint, build,
  regex inventory (1,059 declarations / 201 tests), Logos, and Alys passed.

- [Old Precedence specs](grammar_precedence_spec.cr.txt) preserve the exact
  `4efdafa` source before the current constructor migration. Retirement rationale
  is in [the current feature record](../../precedence-current.md).

Current manifests and the ledger contain only the new baseline. The
[upgrade plan](../../upstream-upgrade.md) links the per-row carry/demotion report
and records current contract changes. Superseded optional-constructor assertions are archived with provenance; current
contract assertions use the new Ruby oracle.
