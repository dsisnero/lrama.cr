# Complete: synchronize main Command repairs into the generator feature

Main has integrated the reviewed Command IO/runtime-name/semantic-name stack at
80aa05ac9b658cd1798fd1551a913c6186b18a88. C1-C6 remain complete at the feature checkpoint; this
packet queues integration, not a new convenience or resolver feature.

1. Read canonical plans/parity.md and docs/handoff/generator/GATES.md. Preserve
   the root feature checkout, shared plans/project store and original stash.
2. In an isolated real clone of the current feature branch, establish fresh gates,
   fetch main and merge it. Inspect conflicts before editing. Keep the feature's
   CRG/PSLR paths, C6 validation/profiling and all existing assertions alongside
   main's IO ownership and name-selection contracts. Do not replace a whole
   feature file with main's version to resolve a conflict.
3. Replay focused tests for any observed conflict/behavior failure before repairing
   it. Integration alone does not need an invented Red. Keep runtime-name drift
   assertions; extend reviewed cases from observed namespace changes if required.
4. Run normal/default/actual Logos, the three Command integration targets,
   CLI/params/typed values, CRG/PSLR and the C1-C6 acceptance commands recorded in
   docs/receipts/product-qualification/README.md. Record actual counts, not guessed
   sums. Vendor pins, ordinary parity counts and native-extension boundaries stay.
5. Use a fresh real SQLite store from the merged seed. If tracked ledger changes
   need reconciliation, use real Porting and review exact rows; never hand-edit
   statuses or reset the root store. Recheck the root inventory limitation after
   synchronization and report its actual remaining diagnostics.
6. Review the complete merge, commit/pull-rebase/push and verify clean sync before
   closing integration. Refresh canonical Where we are / ordered Next up with
   concrete evidence and any blocker. No root stash application or deletion.

Source boundaries: src/lrama/command.cr, generator configuration/templates,
Makefile and normal/generated specs. The isolated main acceptance receipt is
plans/receipts/command-stack-integration/README.md on 80aa05ac9b658cd1798fd1551a913c6186b18a88.
Naming rules cover runtime constants and simple declared semantic tags; opaque
consumer prologue/import/macro declarations remain caller responsibility.

The isolated merge passed full acceptance and a fresh committed-clone audit
(1,982 rows, 17 known warnings). Feature publication and root fast-forward completed
at `1c91182`. Root lint (280) and specs (1,919) pass; root inventory retains a shared
store/export mismatch. Store and stash remain preserved. Evidence:
[main-feature-sync](../../receipts/main-feature-sync/README.md).

Next: read-only release review against main; identify any concrete release blocker
before proposing publication. Whole-feature publication to main requires separate
explicit authorization. Convenience and resolver additions remain deferred.
