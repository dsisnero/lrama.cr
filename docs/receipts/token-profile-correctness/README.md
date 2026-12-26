# C1 token-profile correctness evidence

Phase: [generator correctness C1](../../generator-correctness.md).
Reviewed baseline `dbaf08b`; Ruby lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

- [Red](red.txt): all four `.y`/`.crg` × LALR/IELR configurations fail before
  production edits. Pinned Ruby/C controls pass; compilation/environment failures
  are excluded from behavioral Red.
- [Green](green.txt): sixteen generated execution configurations pass across both
  grammar frontends and both generated lexer backends. Each records eight input
  cases with generated and ordinary/custom lexer controls: 256 complete native
  status/result/profile-call/token-sequence observations. Two source C programs
  execute sixteen status/result controls with an explicit maximal-munch lexer.
- Maintained fixtures: `spec/fixtures/token_profile_correctness/`; regenerate via
  `make spec-token-profile-correctness`, also required by `make spec-crg`.
  Native token snapshots were characterized from the baseline ordinary-lexer
  control, with source C execution independently checking status/result semantics.
  Zero automatic profile calls is the C1 contract, not a source C API claim.
- [iCalendar control](ical-green.txt): the same seven existing specs pass for an
  explicit PSLR grammar with declared lexical precedence. No assertions were
  removed. The supported contextual backend remains the default generated lexer;
  this does not certify experimental PSLR/Logos parity.

Qualification is complete: `make lint test spec-crg spec-logos` passes (252 files,
1,731 specs per frontend), generated lexer/type, parameterized and CLI lifecycle
checks pass. [Gate hashes/counts](gates.json), [partial structural reconciliation](reconciliation.json)
and the two partial-row metadata updates retain the scope. No vendor pin or
ported decision is changed. C2 is next; global PSLR correctness remains unproven.

[Vendor/paper review](../../pslr-verification.md) records independently executed
[vendor selftests](vendor-selftest.txt), [vendor subset conformance](vendor-conformance.txt),
[pinned refs](vendor-refs.json) and [native intake probes](native-pslr-probes.json).
These vendor results do not certify the native generator.

## Inventory isolation

The pre-existing shared `plans/project` store points at preserved/stashed main
Command-IO files absent on this branch, so the initial root `make inventory`
fails its reference audit. That store and the stash remain untouched.

A tracked-branch snapshot under `temp/c1-token-profiles/inventory-checkout/`
bootstraps a separate real Porting SQLite store from the committed JSON seed.
Reference submodules are local clones of the pinned checkouts, not symlinks or
updated upstream trees. Its literal `make inventory-preflight inventory` passes
all 1,982 rows with the known 17 provider warnings. Snapshot checks use the same
wrapper/engine and retain all policies; no discovery/audit check is disabled.

C1 metadata updates are confined to that isolated branch store and
exported through Porting: [Output row](update-render.json) and
[Command row](update-command-render.json), isolated revisions 1 and 2. Status
counts stay 244 ported / 1,449 partial / 248 intentional divergence / 41 skipped.
Native extension coverage remains partial; shared/main
store revisions and imported historical completions are not re-certified here.

After committing, reproduce the clean-store inventory check from a local clone:

```sh
git clone --shared --no-hardlinks --branch feat/crystal-idiomatic-generator . temp/c1-clean
git clone --shared --no-hardlinks lrama temp/c1-clean/lrama
git clone --shared --no-hardlinks racc temp/c1-clean/racc
make -C temp/c1-clean inventory-preflight inventory
```

Set `PORTING_BIN` and `PORTING_GRAMMAR_DIR` as described in `docs/porting.md`.
The local clone preserves the committed vendor pin and obtains its own SQLite
identity; imported ported claims remain historical until separately verified.
