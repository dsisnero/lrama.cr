# Reviewed migration inputs

These are frozen migration inputs, not the authoritative live ledger.
The canonical SQLite seed/export is [ruby_baseline.json](../ruby_baseline.json);
[the adoption record](../../parity/porting-adoption.md) explains its evidence boundaries.
`decision-provenance.json` version 2 pins source, original ledger, tool and reviewed
file hashes and accounts for every original value and destination occurrence.

- `reviewed-declarations.tsv`: all 1,294 original declaration decisions across
  1,299 existing source occurrences. Only four evidence-free `missing` aggregates
  expand; all evidenced decisions retain one exact source identity.
- `reviewed-tests.tsv`: all 453 original test decisions across 595 rows,
  including the corrected helper method. Only missing-only descriptions expand.
- `reviewed-combined.tsv`: the complete union, 1,894 unique rows. This is never
  an overlay of just the pending decisions.
- Scalar maps reproduce both original-input repair reports. The five-entry test
  whitespace map restores exact preexisting canonical IDs after importer trimming.
- Documentation references are the rationale pages already cited by the 13
  divergence notes. Original notes/references/statuses are preserved.
- `toolchain.json` records the tested local build and exact Git engine/app pins.

`ruby scripts/audit/verify_import_maps.rb ARTIFACTS` replays the installed canonical
regex extractor for physical legacy origins, joins to the real native snapshot,
and checks copies, hashes, decisions and all destination sets. It discovers no
replacement baseline and assigns no new parity completion status.

The [older v0.1.3 review](../../parity/baselines/porting-v0.1.3-review/README.md) is
historical. Current results: [engine rebuild and strict imports](../../parity/porting-discovery-rebuild.md).
