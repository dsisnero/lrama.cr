# Ruby discovery fixes, Porting rebuild and strict imports — complete

Validated 2026-12-19. Chiasmus commit
`601b89e519e67a0c9bac6284370389b405730cb3` fixes configured Ruby declaration
coverage. Porting commit `a310f07369c9d546ec731ff10ecea01265162e03` pins and installs
that exact engine revision. Both are pushed on `codex/ruby-discovery-gaps` in
separate attached checkouts; original sibling main checkouts remain untouched,
including the preexisting Chiasmus issue file. No release/archive cache is replaced.

## Engine capability

Configured discovery now captures setters/operators, full lexical owners,
separate `Owner#instance` and `Owner.singleton` methods, and physical occurrences
of repeated declarations. Literal module/class eval strings and heredocs are
parsed without executing Ruby, through at most eight nested bodies. Decoding and
dedentation preserve physical file spans; virtual eval filenames/lines cannot
replace them. Unsupported source, receivers, escapes or interpolation fail closed.

The two generated Racc body-call selectors have conservative static symbol proofs
and retain located source-provider diagnostics. Optional/eigenclass bindings,
structural interpolation and source-map overlap cases have regression coverage.
The pinned parser yields 164 declarations, including constructor line 662 and
reduction line 1301. Legacy/default Chiasmus extractor projection remains unchanged.
These are source inventories, not Ruby runtime or typed callable coverage.

## Every original decision is accounted for

The original regex ledgers remain byte-for-byte unchanged. The canonical installed
regex extractor recovers 1,299 physical declaration occurrences for their 1,294
IDs. Four collapsed IDs are all `missing` with no implementation evidence: Racc
namespace reopenings, two Parser classes, next_token and on_error methods. The
reviewed declaration copy expands these to all real discovered occurrences.
No `ported`, `partial` or divergence decision is duplicated or downgraded.

| Complete reviewed input | Original decisions | Strictly transferred rows |
| --- | ---: | ---: |
| Declarations | 1,294 | 1,299 / 1,299 |
| Tests/helper | 453 | 595 / 595 |
| Combined full copy | 1,747 | 1,894 / 1,894 |

All original values, source/ledger hashes, physical origins and destination sets
are in [version-2 provenance](../inventory/porting-migration/decision-provenance.json).
The test expansion preserves every same-description source occurrence; it does
not choose arbitrary repeated examples or multiply completion claims. Ten new
anonymous examples remain newly discovered `missing` rows. Divergences gain only
explicit documentation roles for rationale files already cited in their notes.
The baseline's five trailing-space test IDs remain intact through an explicit map.

Both complete original inputs are still retried and their repair reports retained:
four collapsed declaration IDs and 55 collapsed test descriptions cannot each
select one arbitrary occurrence. The fully reviewed copies then pass strict
import independently and as a combined input. No scope is excluded, baseline ID
invented or pending-only overlay applied. All former 154 declaration gaps are
resolved or accounted for by the preserved occurrence policy.

## Candidate integrity and boundaries

The final full scan has 1,982 rows. Publishing the complete combined candidate in
scratch, initializing SQLite from it and auditing full scope pass. Its export is
identical to the imported seed: 226 historical `ported`, 217 `partial`, 13
`intentional_divergence`, and 1,526 `missing` rows. The new missing rows reflect
expanded occurrences/new discovery, not implementation regressions or percentages.
Imported statuses remain historical claims; no new `complete` receipt is created.

Full-source reconciliation consumes real source/target snapshots under Ruby's
discovery-only contract. Source body projection retains two located diagnostics;
RSpec runtime limitations remain explicit in sixteen provider reports. Lexical
source occurrences are not runtime test counts. The doctor rejects an omitted
real declaration, stale source pins, incorrect target identities and dropped
combined decisions even after rehashing the working copy.

The [machine-readable result](porting-readiness.json) and
[toolchain record](../inventory/porting-migration/toolchain.json) retain exact pins,
binary/grammar hashes, strict-import totals, diagnostics and audit/export results.
Raw CLI reports and stores remain in `temp/porting-readiness/<run>/`.
The older [v0.1.3 review](baselines/porting-v0.1.3-review/README.md) is preserved.

## Gates and reproduction

Chiasmus: lint 273 files; full suite 1,866 examples, zero failures/errors, two
environment-dependent pending; standalone engine/boundary 125 specs; configured
CLI seven cases; unchanged TypeScript inventory 867 rows passes. Restored pinned
reference fixtures and the verified grammar bundle are used. The syntax-location
fixture now omits a setter RHS because assignment with a value is valid under
that grammar. An earlier watcher failure passed focused and final full reruns;
its assertion and production code were not changed.

Porting: exact dependency installed from Git, default build/specs 42 and full
build/specs 55 pass; lint and protocol/native/SQLite/process capabilities pass.
The CLI regression preserves nine method occurrences and strictly imports three
separate partial decisions. lrama native gates and inventory are recorded in the
main plan; no runtime implementation or vendored pin changed here.

```bash
export PORTING_BIN=/Users/dominic/.codex/worktrees/ruby-discovery/porting/bin/porting
export PORTING_GRAMMAR_DIR="$HOME/.cache/porting/v0.1.3/darwin-aarch64/grammars"
make porting-readiness
```

Use the tested local build until a compatible release containing this engine is
published. A release exposing the same capability flags alone is insufficient;
source/ID-set proofs must pass. The doctor now exits zero for the complete
reviewed transfer and imported-candidate audit/export.

Phase 4 remains **active** for verification/completion policies, receipts,
fresh-clone initialization and the eventual live SQLite gate switch. The current
task—fix discovery, rebuild Porting and rerun strict imports—is complete. Live
regex ledgers and their gates stay authoritative until that adoption is finished.
