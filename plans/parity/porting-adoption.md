# Porting adoption and evidence signoff — active, import review pending

Retried 2026-12-17 with the explicitly invoked
[porting-parity skill v0.1.4](/Users/dominic/.agents/skills/porting-parity/SKILL.md)
and newest verified host release **v0.1.3**. The resolver verified the archive,
checksums and bundled grammars. The binary's `--help` actually exposes
`--import-map`, `--report`, `--require-complete` and `--dry-run`; capability flags
alone were not accepted as evidence of these options.

The [current machine-readable result](porting-readiness.json) records the binary
hash, source revision, scope, diagnostics, ledger hashes and exact import counts.
The [previous v0.1.2 result](porting-v0.1.2-readiness.json) is historical. Runtime,
source/dependency pins and live regex identities are unchanged; Phase 3 is
committed as `98a28a0`. Phase 4 remains open until all legacy decisions transfer
through a reviewed strict import and the adopted evidence workflow is configured.

## What the newest release fixes

Full source scope now succeeds: **1,800 rows**, comprising 254 types, 195
namespaces, 691 methods, 56 constants and **604 lexical test occurrences**.
Namespace/constant discovery and repeated example identities no longer block
this source inventory. The prior v0.1.2 full-scan rejection and missing constants
are resolved at this scope.

Configured discovery explicitly records `test_inventory: source_occurrences`
and `runtime_test_coverage_complete: false`. All 182 file/provider reports are
retained, including 16 partial reports with dynamic contexts/descriptions/groups
and anonymous-example diagnostics. One lexical example inside a loop is one
source row; 604 is not a runtime test count. No valid source files or diagnostics
were excluded to make discovery pass.

Ruby intentionally has no typed adapter. Under the updated skill contract,
`reconcile --typed` uses Ruby discovery and Crystal typed declarations. It
produces **1,800 source / 1,422 target entities**, status `partial`: 229 matched,
136 ambiguous and 1,435 unmapped mappings, with 691 `missing_signature`
diagnostics. This is meaningful discovery-only reconciliation. Missing Ruby
callable signatures limit behavior/arity claims; they are not an adoption blocker
requiring a new Ruby typed adapter. Unmapped symbols still require scoped review.

## Strict import results before and after review

The [identity review and remaining coverage evidence](porting-migration-review.md)
now provide 644 declaration mappings and 64 test/helper mappings, independently
checked against native source spans, Ruby Ripper definitions and original hashes.
Both original ledgers are still retried in full against the same full-scope
baseline using persisted reports, `--require-complete` and `--dry-run`:

| Original input | Rows that would transfer | Untransferred | Outside scope |
| --- | --- | --- | --- |
| 1,294 declaration decisions | 1,140 | 154 | 0 |
| 453 original test rows | 398 | 55 collapsed descriptions | 0 |

The reviewed full test copy expands only evidence-free `missing` decisions to
all their existing lexical occurrences. It strictly transfers **595/595 rows**,
accounting for all 453 original decisions. No example is guessed, baseline row
invented, original input discarded or completion evidence multiplied. Both the
original test repair report and reviewed-copy report are retained.

Remaining declarations comprise 138 runtime-evaluated definitions absent from
the lexical manifest, 11 missing lexical setters, three class/instance identity
collisions and two conditional definitions needing a reviewed merge. This still
blocks four existing evidenced decisions: one `ported` and three `partial`;
the other 150 are `missing`. No invalid rows/statuses, conflicts or unused maps
occur. [Per-row originals and classifications](../inventory/porting-migration/remaining-declarations.json)
retain the unresolved evidence.

The skill says: “If strict import reports `import_incomplete`, keep the original
ledger and gates authoritative.” Declaration import remains incomplete. Existing
output sentinels and both original ledger hashes remain unchanged. No partial
result is published and no pending-only import is layered onto an earlier result.

## Independent workflow checks

A separate SQLite store initialized from the **fresh, unclaimed baseline** audits
all 1,800 rows and exports identical rows. It contains no imported legacy
completion claims. Removing the real `Parser::SYM_ACCEPT` constant from another
fresh seed makes audit fail and identify that exact missing row. These checks
prove store/export and omission detection, not migration completeness or parser
behavior. The readiness harness also rejects the old v0.1.2 binary before scanning
because it lacks the strict-import options, and independently reproduces native
setter loss/class-instance collisions with a five-method Ruby fixture.

Raw envelopes, full provider diagnostics, manifests, SQLite stores and source/
target snapshots stay in `temp/porting-readiness/<run>/`. In particular,
`declarations-import-review.json` and `tests-import-review.json` are the complete
repair reports. No root `porting.json`, authoritative SQLite store or replacement
export has been installed.

## Reproduce and complete this phase

```bash
export PORTING_BIN="$(sh "$HOME/.agents/skills/porting-parity/scripts/resolve.sh")"
make porting-readiness
```

The target exits 1 while declaration import remains incomplete. Checked-in maps
and the reviewed test copy are verified and used by default; JSON operation
results and diagnostics are retained. No toolchain implementation is copied.
For another independently reviewed repair, set `PORTING_DECLARATIONS_IMPORT_MAP` and/or
`PORTING_TESTS_IMPORT_MAP` to versioned JSON maps from original IDs to exact
baseline IDs. Every retry still consumes both complete original inputs and uses
strict dry-run import; the reviewed full test copy is an additional verified check.
Inspect `untransferred_by_status`, `mapping_report`,
conflicts, unused mappings and provenance hashes before accepting a repair.

Continue as one feature phase:

1. Resolve the remaining declaration coverage/identity gaps and runtime-eval
   accounting, then merge true conditional duplicates with provenance. Keep the
   completed source/test identity proofs current. Preserve every original decision;
   never invent baseline rows, narrow scope or downgrade claims to force success.
2. Repeat the full strict dry runs until every original decision is accounted
   for, then publish merged manifests without `--dry-run`. Initialize an isolated
   store from the merged decisions, audit references (including divergence
   documentation), reconcile and compare its export with the seed.
3. Configure verification/completion policies, receipts and fresh-clone setup;
   prove drift/reference/omission failures before switching canonical gates.
   Imported `ported` decisions are historical claims, not new completion receipts.

The ordinary gate remains regex `make inventory`; on this host use the installed
canonical scripts via
`make inventory PARITY_SKILL_DIR="$HOME/.codex/skills/cross-language-crystal-parity"`.
Fresh lint (191 files), test (1,345 examples) and that inventory pass. The readiness
target's nonzero exit reports incomplete identity transfer, not a native test
regression. Build/Logos/Alys and report integration evidence remain from the
completed report phase; this retry changes tooling diagnostics/documentation only.
