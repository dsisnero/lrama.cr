# Declared semantic-name review evidence

Pinned ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

Stacked on `ad5e9cb`, in `fix/command-semantic-names`; the three Command reviews
remain unmerged. Root feature code, shared ledger and original stash are preserved.
[Contract, static model, boundaries and integration handoff](../../parity/command-semantic-names.md).

- [Initial consumer failure](initial-compile.txt): successful generation followed
  by superclass mismatch for AstNode. [Public Command Red](red.txt): 27 examples,
  nine contract failures, no errors. [Green](green-focused.txt): all 27 pass.
- [Fresh verification](verify.json), [request](verify-request.json) and
  [effective config](effective-config.json): source/default/Logos each execute and
  pass eleven contracts, zero skips; 33 direct observations, eligibility true.
  Source establishes output-path acceptance only. Native checks additionally assert
  exact names from prepared semantic type metadata; no C/Crystal type equivalence
  or whole-method parity is implied.
- [Gate hashes/results](gates.json): lint 223 files, default/Logos 1,644 specs each,
  Command IO, CLI lifecycle/report, 17 unchanged source Command specs, preflight and
  isolated inventory (1,982 rows; 17 known provider warnings) pass.
  The completed semantic target executes 44 typed AST consumers and four expected
  opaque-prologue failures. It includes the compiled source C filename control.
  The prior 126-name matrix still executes 528 typed parses. Generated executions
  and negative compilation checks are excluded from direct receipt counts.
- `opaque-*.stderr` retains all four compiler boundaries: an undeclared Ast
  prologue class is not inspected or renamed. Generic/qualified types, imports,
  macros and other metadata domains remain outside this simple semantic-tag model.
- Real `update-*-request.json`, preview and result records refresh only run/render
  partial rows from this isolated project's revision 5 to 7. No complete mutation
  or status change is applied; counts stay 244 ported / 1,449 partial / 248 intentional
  divergence / 41 skipped / 0 missing.
- [Reconciliation](reconciliation.json) remains partial with 853 source missing
  signatures; Ruby discovery-only extraction does not establish runtime parity.

Ordinary Crystal builds ran sequentially with the root cache and TMPDIR under
root temp/. Porting uses its documented private staging cache. A new SQLite
project must reverify its own identity rather than reuse archived eligibility.
