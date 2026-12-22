# Counterexample paths and derivation contracts (queued)

Source evidence: `lrama/lib/lrama/counterexamples/example.rb::initialize` accepts
optional path1/path2 and retains supplied values; native Example currently requires
Array(StateItem) for both. The source constructor can represent missing search
paths independently of later path-item/derivation queries.

First Red: construct an Example with nil paths and assert nil public readers;
compare explicit empty/nonempty arrays, constructor identity and shared-array mutation.
This is an API compilation contract where native currently rejects nil, not an
environment failure. Characterize source invalid queries before choosing checked
native guards; do not replace nil with empty arrays or silently fabricate paths.

Integration scope: fresh/missing/empty and actual shift/reduce/reduce-reduce paths,
state-item identity, transitions/productions used by derivation search, lazy cached
derivations and complete derivation/report strings. Compare full source graphs,
conflict metadata, path sequences and report/CLI outcomes under LALR/IELR and both
frontends. Preserve existing generated execution and diagnostics boundaries.
Nearest upstream counterexample/report tests and the current analysis-report
fixtures own expected behavior. Keep native exception types, integer domains and
C/Crystal output choices explicit; source-only mappings are not runtime proof.

Exit: source-derived Red/Green and complete paired API/search/report payloads,
unchanged valid counterexample CLI output, lint/test/inventory and relevant
frontend/generated-runtime checks, accurate scoped ledger evidence, actionable
CLI lifecycle/full-acceptance next phases, then commit/rebase/push/clean sync.
