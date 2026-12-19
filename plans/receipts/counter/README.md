# Counter completion receipt and adoption acceptance

Captured 2026-12-19 with the exact tested Porting/Chiasmus build in
[the toolchain record](../../inventory/porting-migration/toolchain.json).
`verify.json` is the original CLI envelope with both real collection results,
file/tool/profile fingerprints, captured output and evidence SHA-256.
`complete.json` records the applied revision-checked completion after preview.
`effective-config.json` retains its precise local environment and input closure.
`acceptance.json` summarizes the independently replayed candidate matrix and
links its evidence separately from the live-store receipt.

Only `Lrama::Grammar::Counter#increment` was reverified here. The nine Ruby and
nine Crystal seed cases each check four returned values against the existing
pinned Ruby oracle. This is the existing integer contract, not new Grammar-wide
signoff. All original statuses/notes survive; the canonical export adds one
explicit test reference through Porting's `update` command. The other 225
`ported` claims remain historical imports.

These receipt files preserve provenance for the recorded project identity;
initializing from an export does not restore that identity or its completion DB.
Fresh clones must create local receipts and verify again before new completion.
The acceptance run proves that an absent old receipt cannot certify a new store,
then executes and completes the same real checks in the clone successfully.

Run `make porting-adoption` to replay the migration and acceptance matrix.
[Daily commands and evidence lifecycle](../../../docs/porting.md).
