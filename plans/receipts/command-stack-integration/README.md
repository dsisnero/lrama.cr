# Clean main integration acceptance

Reviewed code: `de950654062f444d4fc9bb9f326c3b333558108b`, stacked commits
`1458351` (Command IO/numeric paths), `ad5e9cb` (runtime namespace), `de95065`
(declared semantic names), prepared for fast-forward from main `c4155c4`.
Source pin remains ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`); racc and dependency pins are unchanged.

## Review findings

No blocking code finding within the qualified scope. The only production diff is
Command name selection. Read/close order and buffered write remain unchanged;
STDIN tests now save an independent descriptor and restore it in ensure. Runtime
name choices are explicit and stable across modes; simple declared tag members
protect emitted companion names using a terminating prefix sequence. Production
code never scans or rewrites prologue code. Test fixtures exercise typed ASTs and
retain four expected opaque-code failures. Existing assertions are preserved.

Review found a missing user-facing changelog entry; this integration adds it.
No new behavior fix or invented Red was needed. The phase receipts retain original
Red/Green. This is an integration review by the maintaining agent, not a claim of
an independent second-agent review or whole-port completion.

## Fresh acceptance

A real clean clone at the reviewed code installed locked dependencies with
`make install`; no copied lib tree, source edit, pin update or inherited SQLite
store was used. Tracked files remained clean through all acceptance commands.
[Gate hashes/results](acceptance-gates.json) record preflight, lint (223), default
and Logos suites (1,644 each), CLI build, generated lexer contracts, IO, 528 runtime
name parses, 44 semantic-name parses and four negative compiles, CLI lifecycle/
report, parameter APIs and semantic values (72 typed parses plus four CLI AST runs).
Seventeen unchanged upstream Command specs pass with installed mise Ruby 4.0.10.

[Fresh project](fresh-project.json): all 1,982 rows audit with the same 17 provider
warnings. Each profile is reverified at fresh revision 0: Command IO 33, runtime
names 396, semantic names 33, all 462 observations pass with zero skips and fresh
eligibility. `verify-*.json`, `config-*.json`, and `request-*.json` preserve the
actual envelopes; no archived project identity was reused. New stores must reverify.

[Ledger review](ledger-review.json): only read/run/render notes/references differ
from prior main; all statuses and the baseline stay unchanged (244 ported / 1,449
partial / 248 intentional divergence / 41 skipped). No ledger mutation or complete
operation occurs during integration. [Reconciliation](reconciliation-summary.json)
remains partial with 853 missing source signatures; it is not runtime proof.

## Boundaries and next scope

Known runtime constants and simple declared semantic names are covered. Arbitrary
consumer prologue/import/macro declarations and qualified/generic type domains are
not analyzed; opaque name conflicts remain caller responsibility. C/header and
Ruby/native IO/exception boundaries remain explicit. Root shared ledger/stash and
the generator feature code are untouched; root inventory retains its known failure.

Next is isolated synchronization of main into the completed C1-C6 generator feature,
retaining CRG/PSLR, supported configuration/profiling and all existing acceptance
contracts. Replay feature acceptance before synchronizing the feature branch.
No convenience API, residual sweep or resolver re-audit is started here.

## Publication blocker

Clean acceptance is complete on `chore/command-stack-acceptance`. Automatic
approval review rejected the direct default-branch push because main publication
was not explicitly authorized. No rejected commit/push command ran; remote main
remains c4155c4. Publishing this non-default candidate is the safe reviewable result,
not a merge or workaround. An explicit user approval is required before a
fast-forward-only update to main. After approval, recheck main has not moved and
publish the exact accepted candidate; replay affected checks if its base changes.
