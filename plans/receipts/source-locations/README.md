# Source-file line projection completion and span verification

Validated 2026-12-19 against ruby/lrama
`6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

`verify.json` records 55 executed source and 55 compiled native observations with
no skipped cases. The complete strings/coordinates/data must equal the committed
source oracle before either collector reports passing counts. `complete-preview.json`
and `complete.json` record preview and applied completion of **GrammarFile#lines**;
`check.json` records the subsequent eligible assessment. The effective configuration
retains the native UTF-8 line-projection policy and exact tool/input fingerprints.

The completed helper preserves Ruby's newline splitting, trailing-empty removal,
interior blank/CRLF/Unicode data, cached array identity and public array mutation
without changing source text. This does not certify the whole GrammarFile/Text
API, arbitrary Ruby encodings/object inputs, or Location's unbounded integer domain.
The other eleven audited public API/class rows remain partial. Native Int32
coordinate/arithmetic limits and exception class names remain explicit boundaries.

The shared receipt also observes location equality/display, partial coordinates,
exclusive line ranges, invalid ranges, tabs, Unicode, negative/clamped columns,
multiline messages and exact final newlines. Source and native input closures
include both file/location implementations, collectors, fixtures/oracle and policy.

`reconciliation.json` retains the automatic name/owner gap and the explicitly
reviewed real native declaration used by the completion policy.

[Complete phase, integration matrix and reproduction](../../parity/source-locations.md).
Fresh stores must verify again; these receipts retain their original project identity.
