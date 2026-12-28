# Grammar design research review

Reviewed source at `d004d48` on the ergonomics child. [Review and primary sources](../../research/grammar-design-review-2026-12-28.md).
Documentation research only: no parser behavior, tests, vendors, dependencies,
core/main branch, or Ruby ledger/export decisions change. Competing generators
were not executed; documentation comparisons are not runtime parity evidence.

Fresh baseline: preflight passes, lint 283 and 1,930 default specs pass. Root
inventory retains its preserved shared-store/export mismatch ([baseline](baseline.json),
[diagnostic](inventory-root.txt)). Current source/test inputs already have both
frontend and full runtime acceptance at E1/branch separation; this document-only
review does not claim those suites were rerun here.

The [generation probe](recovery-probe.json) exits zero and emits
`ERROR_RECOVERY = false` for the maintained AST grammar without `-e`, despite its
error production. This is an observation to correct documentation, not a newly
invented behavioral Red. Recovery error values, helper allocation, generic parsing
and implicit value collection were checked directly in their source functions.

The review recommends fail-fast typed fallible actions before automatic semantic
recovery, provenance/inspection tooling, and explicit value/trivia/entry-point
contracts before optional visitors, modules or incremental architectures. Proposed
features remain unimplemented; E2 is a queued contract, not a completed capability.
Document/JSON/link checks pass. A fresh real committed clone at `8e65935`, with no
inherited store and real pinned vendor clones, audits 1,982 rows with the known
17 provider warnings and stays clean: [result](committed-clone.json),
[log](committed-clone-inventory.txt). This is structural audit evidence, not a
vendor migration or new verification eligibility. Research review is complete;
E2 and vendor triage remain separate proposed behavior/migration work.

The later user request adds [blog/vendor update readiness](../../research/vendor-update-readiness-2026-12-28.md).
Read-only GitHub metadata freezes master/release comparisons, including the API
file-list cap, in [upstream-check.json](upstream-check.json). This is not an executed
upgrade or complete inventory delta. The experimental PSLR head remains its pinned
comparator; ordinary vendor and Racc working trees stay unchanged.
