# Linked-diagram semantics verification

Validated 2026-12-19 against ruby/lrama
`6e5d75d9679195e0973e87b7d0736da0dfb6549c` and railroad_diagrams 1.1.0.

`verify.json` is the original successful Porting envelope: eight actual Ruby
checks and eight compiled native checks, their collection counts, tool/input
fingerprints, captured outputs and evidence SHA-256. `check.json` is the subsequent
eligible policy assessment with the existing implementation and test references.
`effective-config.json` records the exact selected workflow and public environment.

The profile captures the pinned source library/template, native source and
Codespan source, collectors, fixtures/oracle, configuration, and staged reference
gem libraries. `prepare_diagram_verification.rb` stages installed railroad_diagrams
1.1.0 and REXML under `temp/`; their bytes are included in the receipt. An explicit
UTF-8 locale allows the isolated source check to read the Unicode cases.

The oracle compares ordered section identities, every visible SVG label/link,
reverse references, complete HTML link integrity, repeat rendering and unchanged
rule displays, RHS symbol identities and original-rule pointers. Native geometry/style, the four-field section record and
unsupported Ruby ERB/text/gem APIs remain explicit boundaries. Accordingly,
**no `complete` operation was applied**: the class and three audited entrypoint
rows are partial. Eligibility proves the scoped policy, not full API parity.

[Capability, tests, deliberate collision improvement and reproduction](../../parity/linked-diagrams.md).
[Workflow commands](../../../docs/porting.md#additional-scoped-verification-profiles).
Fresh stores must verify again; this archive retains its original project identity.
