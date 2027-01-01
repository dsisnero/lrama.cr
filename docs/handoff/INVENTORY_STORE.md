# Complete maintenance: configured inventory store

[Red/Green and real SQLite acceptance](../receipts/inventory-store-isolation/README.md)
record the repair. This branch selects `plans/ergonomics/project` in `porting.json`,
with adjacent receipt storage. The wrapper honors that path for every operation;
explicit isolated-adoption directory overrides retain their existing behavior.

Root inventory passes all 1,982 rows and export equality, with the same 17 known
provider warnings. The normal gate includes path assertions and real SQLite
bootstrap/drift-rejection tests. The preserved `plans/project` and
`plans/receipts-local` database bytes and original stash ref remain unchanged.
No decision/status, vendor pin or completion claim changes.

Next product task: [U0 type-declaration registry](vendor/TYPE_DECLARATIONS.md).
The 330 pending stale claims and canonical vendor migration remain open.
