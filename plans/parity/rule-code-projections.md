# Public rule code projections (queued)

Source `lrama/lib/lrama/grammar/rule.rb:126-129` returns nil from
`translated_code(grammar)` without token_code, otherwise constructs
`Code::RuleAction` and returns its translated output. Native Rule has raw token
and display/location-reference projections but lacks that callable.

First Red: a prepared no-action rule must answer `translated_code(grammar)` with
nil. Continue through action-bearing rules, tagged/named/numeric/midrule/location
references, source spans, error payloads and rule diagram/query consumers.
Inspect the existing native generator translation path and source Code::RuleAction
before deciding the supported public representation; keep the C-versus-Crystal
output language boundary explicit with complete per-language translation fixtures.

Exit checks: exact raw/projection metadata, complete error and translated-output
fixtures, integrated diagram/action queries, LALR/IELR and source C/native semantic
execution across both frontend/generated lexer modes. Reuse reference/quoting and
runtime trace evidence without weakening assertions. Run lint/test/inventory,
review scoped ledger states and receipts, refresh the next capability phase,
commit/rebase/push and verify synchronization. Do not call a whole Rule class
ported from the initial nil projection test alone.
