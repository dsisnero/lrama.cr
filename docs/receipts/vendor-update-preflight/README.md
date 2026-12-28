# Vendor update preflight — blocked before mutation

User prioritized vendor update/main qualification before E2 and requested real
Porting migration with forward integration. Current main is scoped acceptance,
not complete port parity: 244 ported, 1,449 partial, 248 intentional divergence,
41 skipped. Old pin remains `6e5d75d`; target is frozen at `15a5a018`.

An isolated real clone from main `80aa05a` installed the locked dependencies.
Fresh preflight, lint 223, default 1,644, inventory 1,982/17 known warnings and
build pass. [Baseline](baseline.json). Root checkout/store/stash remain preserved.
No behavior test was invented for this comparison/preparation work.

Full local Git comparison has 254 commits and **528 changed files**, 41,445 added
lines and 3,695 removed lines: [file list](vendor-files.tsv). This replaces the
previous capped 300-record API list as a file inventory.

Real pinned Porting `vendor-diff --include-tests --include-added --emit-refresh`
generates the [unapplied proposal summary](proposal-summary.json): 4,052 rows,
2,327 additions, 257 retirement candidates, 1,725 survivors. The original full
1,982-row manifest is retained. Generated old/new manifests, scope and proposal
remain under the isolated checkout's `temp/vendor-refresh-full`; regenerate with
the [exact commands](commands.json); [Porting result](porting-emit-refresh-full.json).
No ledger status was hand-edited and no migration was applied. Retirement/move
candidates need actual review, including ten old ported rows not carried by this
proposal. New missing rows are not completed functionality.

## Migration gate

The installed skill is newer than the pinned custom tool. That tool rejects
`--include-untracked` but supports the core full-manifest refresh workflow via
`--include-added`. Its Ruby report compares 1,378 non-test declarations and
reports changed=0, because it lacks modern content-fingerprint comparison.
This is explicitly **not** evidence that unchanged-ID Ruby bodies are unchanged;
full Git shows substantial changes. [Limited report](porting-vendor-diff-legacy.json).

The skill resolver initially fails on external-volume AppleDouble metadata. The
same unmodified resolver on native temporary storage verifies v0.1.6 and all its
bundle checksums successfully. However, on the **same old vendor pin** it discovers
1,800 rows instead of 1,982: 1,112 old IDs disappear and 930 new IDs appear.
Repeating with the old pinned grammar bundle still gives 1,800 rows, so switching
grammar bundles alone does not restore the old inventory. Tests remain 604, but
method/type/namespace/constant coverage changes. [Identity comparison](toolchain-id-comparison.json).
Source inspection now identifies the lineage split: current Chiasmus `fd8f3ce`
does not contain the published Ruby inventory fix `601b89e` used by the pinned
custom Porting build. A compatible integration is being tested in isolated
tooling clones; this finding alone does not qualify a new binary.
Do not adopt that tool or rewrite the ledger to make the count match.

The existing published CLI regression gives a focused acceptance check: the
verified v0.1.6 CLI finds only three of nine method declarations, while the pinned
custom tool finds all nine. This covers setters, distinct receivers, repeated
branches and literal-eval declarations. [Red](tooling-ruby-red.json),
[pinned control](tooling-ruby-pinned-control.json). The source is the unchanged
`a310f07` Porting regression, exercised through the real CLI.

A separate body-only Ruby fixture also exposes the missing end-to-end coverage:
Git reports one modified file but v0.1.6 reports zero changed declarations.
[Actual CLI result](tooling-ruby-body-red.json). Generic Ruby discovery omits
source spans; the published Ruby inventory fix supplies physical spans. The
combined build must pass a real body-change regression as well as identity checks.

Next concrete action: establish a reviewed Porting build with the validated Ruby
identity/coverage behavior and content-aware refresh, or review a complete lossless
identity migration. Prove the unchanged old baseline first, then regenerate the
new-vendor proposal. Do not publish a vendor bump or merge it into native branches
while this gate is unresolved. [Active packet](../../handoff/vendor/U0.md).

The upstream IELR/table-layout/typed-inline changes are material. Consult the full
new source and regression fixtures during later behavior phases; DeepWiki's code
index is stale and is only a navigation hint. No assertion is made that the current
native runtime exhibits the upstream IELR defect before reproducing it.

Fresh ergonomics checkout gates in this continuation: preflight, lint 283 and
1,930 default specs pass. Root inventory reports the recorded shared-store/export
mismatch; it was left intact. [Results](ergonomics-baseline.json),
[known inventory failure](ergonomics-inventory-known-failure.txt). Main
qualification above was performed in the isolated real clone, not this shared store.
