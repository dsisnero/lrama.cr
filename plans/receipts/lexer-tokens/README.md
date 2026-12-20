# Lexer-token verification and Tag member completion

Validated 2026-12-20 against ruby/lrama
`6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

`verify.json` records 70 executed source and 70 compiled native observations:
67 complete paired token/evaluator observations and three explicit domain outputs
asserted against separate source/native expectations. Boundary differences are
preserved in full, not counted as equality. Both collectors must match all of
their committed expected outputs before reporting passing counts.

`complete-preview.json`, `complete.json` and `check.json` record preview, applied
completion and eligible reassessment for **Tag#member**. The exact profile,
source/native/dependency closure, tests, fixtures, UTF-8 environment and tools are
recorded in `effective-config.json` and the receipt fingerprints.

Completion covers String interior slicing and empty-input diagnostic behavior;
location is unused. Wider token classes/constructors remain partial for required
locations, raw integer/String storage, initial referred Boolean, Int32 domains,
freezing/hash and native runtime exception-class conventions. No source C runtime,
reference-scanning or deferred resolver signoff is claimed.

`reconciliation.json` retains the real native declaration, reviewed mapping and
unresolved automatic Ruby qualified-name/owner normalization.

[Full capability and native boundaries](../../parity/lexer-tokens.md).
Fresh stores must reverify; archived receipts retain their original project identity.
