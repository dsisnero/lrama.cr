# Parser class-name review evidence

Pinned source: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

This phase is stacked on the published Command IO review `1458351`, in
`fix/command-class-names`. Neither review is merged into main. Root feature code,
the shared ledger and original stash are preserved.
[Scope, policy and concrete next handoff](../../parity/command-class-names.md).

- [Red](red.txt): sixteen specs, seven contract failures before implementation;
  the existing nine specs pass. [Actual compile Red](red-compile.txt) shows native
  generation succeeded but Int32 is already a struct. [Source control](source-int32.txt)
  records the compiled C consumer. [Focused Green](green-focused.txt) passes sixteen;
  final normal suites include all sixteen after the full namespace expansion.
- [Verification](verify.json), [request](verify-request.json) and
  [effective configuration](effective-config.json): source/default/Logos each collect,
  execute and pass 132 filename contracts, zero skips; 396 direct observations total,
  eligibility true. Native checks also assert exact generated class names. Source
  proves output-path acceptance, not C/Crystal class API equivalence.
- [Gate hashes/results](gates.json): lint 223 files, default/Logos 1,633 specs each;
  Command IO, CLI lifecycle/report, 17 unchanged upstream Command specs, preflight and
  real isolated inventory (1,982 rows; 17 known provider warnings) pass.
  The classname gate executes 528 Int32/custom AST parses with prologue visibility,
  across both grammar frontends and generated lexers; all frontend output bytes
  match. These executions and the source C control are excluded from direct receipts.
- [Default runtime namespace](runtime-default.txt) and
  [Logos runtime namespace](runtime-logos.txt) are compiled observations. The gate
  compares their derivable names with the 126-entry explicit policy. Constants with
  underscores cannot be produced by basename derivation. New or stale reserved names
  fail the gate instead of silently changing parser names per process or frontend.
- Real Porting `update-*-request.json`, preview and result records refresh only the
  run/render rows, advancing this isolated project from revision 3 to 5. Both remain
  partial; no complete mutation is applied. Counts stay 244 ported / 1,449 partial /
  248 intentional divergence / 41 skipped / 0 missing.
- [Reconciliation](reconciliation.json) remains partial with 853 missing-signature
  diagnostics. Ruby discovery-only extraction is not runtime parity proof.

The finite policy covers the generated runtime and optional lexer imports at the
locked toolchain. Constants introduced only by consumer prologue code are outside
this policy. Ordinary builds run sequentially using the root cache and TMPDIR under
temp/; Porting uses its documented private staging cache. Archived receipts identify
this checkout; new stores must reverify their own identity.
