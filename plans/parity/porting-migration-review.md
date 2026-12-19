# Historical identity review — checkpoint 0d10fc1

This historical checkpoint is superseded by the [completed discovery rebuild](porting-discovery-rebuild.md).
Its original data is preserved in the linked archive; current migration inputs use
version-2 provenance.

Reviewed 2026-12-17 against source `6e5d75d9679195e0973e87b7d0736da0dfb6549c`
and verified porting v0.1.3. This is a migration checkpoint, not phase completion
or a new implementation-parity claim. The authoritative regex ledgers and their
statuses/references/notes remain unchanged.

## Reviewed data and independent checks

[Declaration mappings](baselines/porting-v0.1.3-review/declarations-import-map.json)
contain 644 identity changes. 640 require the same source file, canonical kind
and unique leaf name. Ruby method matches additionally require exactly one
lexical Ruby definition and matching native source-name span, checked with the
standard library's Ripper AST. Class/namespace/constant token spans are checked
against the actual source bytes. These checks rejected class/instance collisions
which a naive name-only map would have accepted.

Four enclosing-class cases were inspected individually: Symbol's constructor
versus nested Id's constructor; GrammarFile's inspect versus nested Text's inspect;
and the explicit singleton ERB.render and OptionParser.parse definitions. Their
instance methods remain unresolved where native discovery lacks distinct IDs.
The maps retain exact native IDs and never substitute a getter for a setter.

[Test mappings](baselines/porting-v0.1.3-review/tests-import-map.json) contain
63 unique lexical example occurrences plus one corrected helper classification:
`IntegrationHelper.test_parser` is a Ruby helper method, not an RSpec example.
Its original `missing` decision is retained under the existing method ID.
Repeated descriptions were not assigned to arbitrary occurrences.

[Review evidence](baselines/porting-v0.1.3-review/review-evidence.json) pins the
source revision, discovered ID-set hash, original ledger hashes and source-file
hashes, with per-map source lines and manual rationale. Run
`ruby scripts/audit/verify_import_maps.rb temp/porting-readiness/<run>` to check
it against real `full.json` and `discover.stdout.json` CLI artifacts. It validates
identity data; it does not discover a replacement baseline or assign statuses.

## Preserve all original test decisions

All 453 original test rows are `missing`, have no implementation evidence and
carry their original baseline notes. 55 rows collapse several same-description
source examples. The [reviewed full test copy](baselines/porting-v0.1.3-review/reviewed-tests.tsv)
expands each such decision to **every existing matching lexical occurrence**.
It contains 595 rows: 594 examples and the corrected helper method. Ten newly
discovered anonymous examples have no original legacy row and remain baseline
`missing` entries; no baseline identity is invented or removed.

[Test-copy provenance](baselines/porting-v0.1.3-review/test-copy-provenance.json)
keeps every original value and maps every original row to its complete destination
set, including owner, description and source location for occurrences. The
verifier checks the entire original input, exact destination union, statuses,
references, original notes and both file hashes. Only evidence-free `missing`
decisions can expand. This policy cannot multiply `ported` or `partial` claims.
Five existing canonical test IDs retain trailing spaces from legacy projection;
a [small explicit map](baselines/porting-v0.1.3-review/reviewed-tests-import-map.json)
restores these exact IDs after the importer's trimming, without editing the baseline.

The original 453-row import and its repair report are always retained. The
reviewed full copy then passes `--require-complete --dry-run`: **595/595 rows,
zero untransferred decisions**, accounting for all original 453 rows. This is
not a pending-only overlay or a narrowed scan. No live ledger is switched.

## Complete-input results and remaining declaration work

| Input | Original v0.1.3 retry | Current review |
| --- | --- | --- |
| 1,294 declaration decisions | 496 transferable / 798 unresolved | 1,140 transferable / 154 unresolved |
| Original 453 test rows | 334 transferable / 119 unresolved | 398 transferable / 55 collapsed descriptions |
| Reviewed full test copy | Not available | 595/595 strict transfer, preserving all 453 original decisions |

All source scope remains included. No conflicts, invalid rows/statuses or unused
mappings occur. The current [readiness summary](porting-readiness.json) and
[unmapped v0.1.3 snapshot](porting-v0.1.3-unmapped-readiness.json) preserve this comparison.

[Every remaining declaration decision](baselines/porting-v0.1.3-review/remaining-declarations.json)
is retained, including original values/evidence. They split into:

- **138 runtime-evaluated declarations** inside generated parser `module_eval`
  strings. These are outside the current lexical inventory; their legacy runtime
  decisions still need representation or an explicit reviewed migration policy.
- **11 real lexical setters** absent from the current native manifest.
- **Three class/instance collisions:** Diagram.render, ERB.render and
  OptionParser.parse lack distinct instance identities.
- **Two conditional Output.erb definitions** sharing one API, needing a reviewed
  duplicate-decision merge with provenance.

Four unresolved decisions already have evidence: `State#closure=` is `ported`;
`State#item_lookahead_set=`, instance `OptionParser#parse` and generated
`Parser#initialize` are `partial`. Their statuses are preserved, not downgraded
or redirected to unrelated declarations to make strict import pass.

The small [provider fixture](../../spec/fixtures/porting_inventory/coverage.rb)
independently exposes five lexical method definitions (one setter and two
class/instance pairs). v0.1.3 emits only two method rows. The evaluated-string
method is deliberately distinguished from lexical definitions. The readiness
target runs this fixture in its own scratch source root and retains the raw
manifest; vendor files are unchanged.

## Acceptance and next capability

`make porting-readiness` loads the checked-in maps by default, validates their
source/provenance proof, reruns both complete original inputs, then strictly
checks the reviewed full test copy. It exits 1 solely because declaration transfer
remains incomplete. Fresh-baseline SQLite audit/export, full-source reconciliation
and omitted-constant rejection still pass under the explicit discovery-only Ruby
contract. Tests of wrong-source maps, stale source pins and a dropped test-copy
row (even with a recomputed hash) all fail as required.

Continue Phase 4 as the full migration/evidence capability: resolve declaration
coverage/identity gaps and eval-surface accounting, combine true duplicates with
provenance, then publish complete merged decisions into an isolated store, audit
references and configure verification/completion/fresh-clone gates. Until every
original decision is accounted for, the original ledgers and gates stay live,
following the [invoked skill](porting-adoption.md).
