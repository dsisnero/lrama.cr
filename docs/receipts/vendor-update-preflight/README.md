# Vendor preflight — tooling qualified, source review active

Main is an accepted native scope, not a complete port: 244 ported, 1,449 partial,
248 intentional divergence and 41 skipped rows at the current 1,982-row pin.
The source remains `6e5d75d`; the reviewed update target is `15a5a018`.
No vendor checkout, ledger migration or new completion has been applied.

## Accepted toolchain

The published custom app `5cdcfd034ff16f1ea4bab5ae2a11476f442fcb08` pins engine
`5c65993933a47991ffeb0def11fd4642186b4b02`. No dependency override remains;
every unrelated lock entry and all verified release caches are unchanged.
Engine gates: lint 274, full 1,877 examples with zero failures/errors and two
existing environment pending, standalone 135, native bytes, five CLI variants,
and all fourteen Ruby cases with the old pinned grammar. App gates: lint 15,
default 47, full 66 and three focused real Ruby CLI cases, all without pending.

The exact binary preserves every old ID, subject, baseline field and the complete
SQLite export: [qualification](toolchain-qualified.json). Audit is clean; the
same 17 provider-report failures are aggregated in one warning. The isolated
main-based branch passes preflight, lint 223, default/Logos 1,644 each, generated
lexer contracts, inventory 1,982 and build: [gates](main-tool-adoption.json).
The root shared store and original stash remain preserved. Root's recorded
store/export mismatch is distinct from these successful isolated-clone gates.

## Current full comparison

Full local Git comparison has 254 commits and 528 changed files, 41,445 inserted
and 3,695 removed lines: [complete file list](vendor-files.tsv).
The accepted tool compares all 1,982 old rows: 1,307 unchanged, 418 changed,
257 retired and 2,327 added. The full report contains all 3,002 units.
The unapplied proposal contains 4,052 rows with 1,725 survivors and flags
334 stale claims: 77 historical ported and 257 partial.
[Current summary](reviewed-preview-summary.json).

The new manifest matches the earlier proposal exactly; the repaired content
comparison now detects four additional value changes beyond the provisional
414, and two additional stale partial claims beyond its 332. None of the 77
historical ported IDs has a matching current completion policy in the workflow
files. Review/reverification remains required; a hash or structural audit does
not certify behavior. [Ten ported retirement candidates](ported-retirements-preliminary.json)
include removed lexer helpers, changed IELR grouping and state/lookahead helpers;
no automatic mapping or carried completion is approved by that preliminary review.

Next: review all identity/behavior changes, establish latest-source normative
fixtures and Reds, and use only real revision-checked Porting migration/export
in an isolated store. Qualify main before merging forward into core and ergonomics.
Do not merge the native child wholesale into main. [Active packet](../../handoff/vendor/U0.md).

## Preserved evidence

The old verified release discovered only 1,800 rows at unchanged source, losing
method identities and hashing only names. The published Ruby fix was on a
separate lineage from the newer C#/SML work. The combined integration restores
all 1,982 rows; constant values and sibling heredocs needed a further span repair.
[Identity Red](tooling-ruby-red.json), [name-only hashes](tooling-ruby-name-only-hashes.json),
[constant Red](tooling-constant-maintained-red.txt), [original main baseline](baseline.json).
Older provisional summaries are retained as historical, explicitly incomplete
results. The previous 414/332 counts are superseded by the current 418/334.
Full source review also covers context outside captured declaration extents;
DeepWiki's index is only a navigation aid, not proof of current behavior.

Fresh committed main-based clone bootstrap also passes 1,982 rows with the exact
accepted toolchain: [bootstrap](main-tool-bootstrap.txt). The main-based update
branch now includes the syntax component at `21c284b`: normal default/Logos
1,646 and parameterized runtime controls pass. The required tagged semantic
acceptance remains Red. No vendor pin, real migration or forward merge occurred.
[Source contracts](../vendor-source-contracts/README.md).
