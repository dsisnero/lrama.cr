# Main-to-generator feature synchronization

Feature parent `4bccc3a`; main parent `80aa05a`. Main's Command IO/naming repairs
are combined with the completed C1-C6 generator. Vendor pins and ordinary parity
counts remain unchanged. This is integration evidence, not a new whole-port claim.

## Merge and ledger review

Production code and Makefile merge automatically. Conflicts were confined to
`plans/inventory/ruby_baseline.json` and two planning documents. No new runtime
failure or invented Red was needed. [Byte review](merge-review.json) proves the
feature Command workflow/CRG/PSLR paths and generator/template bodies are retained,
while main's render/name-selection body is retained. Existing assertions remain.

The initialized isolated SQLite store was preserved. Real Porting preview/update/
export operations reconcile only Command read/run/render notes/references at
revisions 0 through 3. [Reconciliation](ledger-reconciliation.json) preserves C1
render evidence alongside main's new evidence; the separate Output#render row
stays unchanged. No status or complete mutation occurs. Counts stay 244 ported /
1,449 partial / 248 intentional divergence / 41 skipped (1,982 rows).

## Executed acceptance

[Gate records](gates.json) retain commands, timing and raw hashes. Lint checks 280
files; default/actual Logos each pass 1,919 specs. Focused merge contracts pass all
76 examples. The full serial `make -j1 spec-crg` passes: C1 scanner controls, 100 C2
configurations, pure LAC, 1,060 C3 witnesses/40 configurations/80 acceptance controls,
native literals, 48 PSLR runtime configurations/100 event traces, product smoke,
absent-directory sample generation, example snapshots, CRG and PSLR fixtures.

[Matrix](matrix.json): 144 current supported passes, eight pinned-main controls,
12 explicitly unprofiled fallback controls, 24 explicit rejections. Both actual
oracle frontends pass all 61 requirements and 13 extra grammars; Logos adds 30
seeded random/pattern controls, zero differences. [Default](oracle-default.md),
[Logos](oracle-logos.md). Existing profile-scanner/Logos boundaries are unchanged.

All Command gates pass: 528 runtime-name typed parses, 44 semantic-name parses,
four explicit opaque-code compilation boundaries and IO/old-output preservation.
CLI lifecycle/report, native/common/parse/lex parameters, Ruby/C runtime reference,
semantic values, profiling, CLI build, example builds and all samples pass. Actual
valid/invalid MiniLang/iCalendar statuses and JSON API rejection pass; recorded in
[examples](example-execution.json) and [JSON](json-api.log). Generated tracked
examples/samples remain unchanged. Only owned untracked Mach-O build products
were removed after execution; [cleanup](build-product-cleanup.json).

Performance runs require semantic/status/action/error-position compatibility
before timing. [Raw/projection proof](performance-compatibility.json),
[data](performance-results.json), [report](performance-report.md) preserve the
existing presentation boundary. Fixed workloads/one host do not prove universal
capacity, equivalence or improvement.

Three profiles are reverified against the reconciled project: IO 33, runtime names
396, semantic names 33 (462 observations), all pass with zero skips and fresh
eligibility. `verify-*`, `request-*`, and `config-*` archive actual Porting outputs.
The isolated inventory passes 1,982 rows with 17 known provider warnings. Root
baseline had nine missing references; the synchronized root result is recorded below.
The store and stash remain untouched.

## Committed-clone acceptance and publication

A fresh clone at merge commit `76c060a` bootstraps its own store from the merged
seed and audits all 1,982 rows with the known 17 warnings. [Result](committed-clone.json),
[log](committed-clone-inventory.txt). It inherited no store and stayed clean. This
is structural bootstrap/audit evidence; it does not reuse prior-project eligibility.

The feature and isolated integration branches were published at `1c91182`; the root
feature checkout fast-forwarded to that tested checkpoint. Main remains `80aa05a`.
[Root results](root-synchronized.json): lint passes 280 files and default specs pass
1,919 examples. Root inventory exits 2: `Store differs from committed export; export
reviewed ledger changes before continuing`. The missing-reference failure no longer
occurs. This preserved shared-store mismatch is a remaining root gate limitation;
the isolated audit does not make that gate Green. No store reset/export overwrite
or stash application/deletion occurred. Original stash remains
`e58ba9aab4b0e1339d9ae5e648244c8065c24fcf`.

Synchronization is complete at the documented boundary. Next is a read-only release
review of the completed generator feature relative to main. Publishing the entire
feature to main needs separate explicit authorization; the prior permission covered
the reviewed main Command repair stack. Convenience and resolver work stay deferred.
