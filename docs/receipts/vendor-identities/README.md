# U0 identity migration rehearsal — not published

Frozen target `15a5a018d11f59d04503b7591ce716d35f2bb565`; canonical vendor/export
remain at `6e5d75d9679195e0973e87b7d0736da0dfb6549c`. Work ran on isolated
`chore/vendor-main-update`. No main/core/ergonomics product changes, canonical
ledger mutations, or new completion claims are part of this checkpoint.

## Complete comparison and conservative identity decisions

[Fresh baseline](baseline.json) matches the recorded root inventory mismatch;
isolated preflight/lint/default/inventory pass. Crystal builds ran sequentially
with the absolute root `.crystal-cache` and `TMPDIR=temp/vendor-update-logs/tmp`.

The real pinned Porting binary regenerated every old/new occurrence. Counts and
proposal hash match the earlier preview: 1,982 tracked/compared, 1,307 unchanged,
418 changed, 257 retired, 2,327 added; proposal
`22be7e4199bb97285cde577900a5bc43142d358dbad6673dd92845d2e1a45ec7`.
All 3,002 delta records are in [comparison-units.jsonl](comparison-units.jsonl).
This is a complete discovery/accounting index, **not** a completed native behavior
review of those records. Source content hashes do not certify runtime behavior.

[142 mappings](mappings.json) carry existing decisions, never upgrade them:

- 133 partial RSpec rows match uniquely in both directions by file, kind, label
  without the offset suffix, and exact source-body fingerprint.
- Seven duplicate example bodies are disambiguated by unchanged enclosing context
  and setup: `-v` versus `--verbose`, and five distinct header-path contexts.
  The preceding 340 bytes and body hashes agree; pairing by ordinal alone was not used.
- Two `Output.erb` definitions retain their existing intentional native/C-template
  divergences. Keyword and positional ERB branches have distinct identical old/new
  bodies and unchanged branch meaning; only Ruby offset suffixes changed.

[115 unmatched retirements](unmapped-retirements.jsonl) are not forced onto new APIs:
58 methods and 57 changed/replaced test identities. These include the ten previously
reviewed ported helper retirements, source Pipeline/inline and state-analysis
refactors, and generated Racc reductions. Removing an obsolete source identity does
not delete native behavior or certify any replacement. Remaining Git/context and
native assessment work stays open; the index does not imply it was completed.

## Real SQLite rehearsal and safety checks

The CLI applied `scope`, initialized a **new** reviewed-migration store from the
exact old manifest, ran `refresh`, previewed then applied [this request](migration-request.json),
and exported through Porting. [Migration receipt](migration-receipt.json),
[structural audit](audit.json), [summary](summary.json).
All 1,725 survivor rows are byte-for-byte equivalent as JSON objects. All 142 mapped
decisions and reference arrays are preserved exactly. Test names/IDs acquire only
their new offset suffixes. The export has 4,052 rows:

| Status in rehearsal only | Rows |
| --- | ---: |
| Historical ported | 234 |
| Partial | 1,359 |
| Intentional divergence | 233 |
| Skipped | 41 |
| Missing / native assessment outstanding | 2,185 |

The structural audit finds all 4,052 source identities and has zero errors. It
aggregates **35 target-source test-provider report failures**, compared with the
17 at the unchanged canonical pin. These are source-discovery/provider boundaries,
not executed Ruby or native test results; they remain to be assessed during target
qualification. The structural audit is not behavior acceptance. Replaying the same operation is idempotent and leaves
the complete export unchanged. [Negative checks](rejection-checks.json) reject a
stale revision, wrong proposal hash and duplicate target; the export remains
unchanged after all three failures. This is migration validation, not behavioral
Red/Green for the parser port. The initial request's blank `old_id` was corrected
as a harness/schema error; it is not counted as a parser Red.

[The real stale worklist](stale-claims.json) still has **334 pending, zero certified,
and 334 missing policies**: 77 historical ported and 257 partial rows. Discovery
and successful migration do not renew their evidence. Existing imported ported
counts remain historical. The 2,185 missing rows are not silently reclassified as
ported, partial or skipped to make the update appear complete.

## Reproduce and continue

From `temp/vendor-main-update`, configure the pinned binary/grammars from
`docs/porting.md`, then run:

```sh
ruby scripts/porting.rb vendor-diff --language ruby \
  --from 6e5d75d9679195e0973e87b7d0736da0dfb6549c \
  --to 15a5a018d11f59d04503b7591ce716d35f2bb565 \
  --include-tests --include-untracked --include-added --limit 10000 \
  --out temp/identity-review/full-snapshots \
  --emit-refresh temp/identity-review/full-refresh
```

`--include-added` is required: an unrestricted report alone still emits a
survivor-only refresh if that flag is omitted. Assert 4,052 manifest rows and the
proposal hash before any application. Temporary rehearsal config/store and full
export remain in `temp/identity-review`; do not copy that export over the canonical
seed. Recreate a fresh store and use its current revision for a new request.

Next is [current-source contract qualification](../../handoff/vendor/CONTRACTS.md),
starting with reproducible Type-location and explicit-rule trace Reds. Warning
options and graph identity semantics are further affected contracts, not inferred
completed work. Finish the full source/native assessment, establish reviewed
policies and reverify affected claims before canonical migration/main acceptance.
U0 remains active; no forward merge or E2 work is authorized by this rehearsal.

## Ergonomics handoff refresh

The isolated review checkpoint is `e9fef23f614596e1375ac5c6605c686b7af5687d` on
`chore/vendor-main-update`. Commands and source paths above refer to
`temp/vendor-main-update`. This branch mirrors documentation and evidence only.
[Root gates](root-gates.json) retain the known shared-store/export mismatch; root
preflight/lint/default pass. Main/core pins, canonical export and original stash
remain unchanged. The 4,052-row export is a temporary rehearsal, not the live ledger.
