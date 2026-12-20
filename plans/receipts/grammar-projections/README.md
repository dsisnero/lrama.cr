# Grammar-root projection verification and Code equality completion

Validated 2026-12-19 against ruby/lrama
`6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

`verify.json` records twenty executed source and twenty compiled native
observations. Complete root/token/wrapper/setter/translation/equality data must
match the committed source oracle before either collector reports success.
`complete-preview.json`, `complete.json` and `check.json` record preview, applied
completion and subsequent eligible assessment for **Grammar::Code#==**. The exact
selected policy, native/source/dependency/fixture input closure and public UTF-8
environment are retained in `effective-config.json` and the receipt fingerprints.

The completed helper compares wrapper class, type and token value, ignoring
location exactly as the source. Native hashing follows value equality, while Ruby
retains its separate identity-based Hash/eql? convention; no hash parity is claimed.
Other audited root, wrapper and record APIs remain partial for native type,
record/constructor/numeric domains and source-language differences. The wider
Grammar API and deferred resolver behavior are not certified by this receipt.

`reconciliation.json` records the actual operator declaration and its reviewed
binding alongside the unresolved automatic name/owner mapping.

[Complete capability, migration details and execution matrix](../../parity/grammar-projections.md).
Fresh stores must reverify; these receipts retain the original project identity.
