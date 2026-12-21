# Normalized-rule replacement and index lifecycle evidence

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

`red-rules.txt` and `red-index.txt` retain separate missing-setter compiler Reds.
`red-fill-return.txt` records the behavioral nil-versus-array return failure after
both setters existed. `green.txt` records four contract specs and two native
boundary specs passing. Command: `crystal spec spec/normalized_rules_spec.cr`.
The implementation preserves shared storage and append semantics; no assertions
were weakened. Collector setup/compiler issues and the initial process-address
error fixture are not Red evidence.

`verify.json` records sixteen collected/executed/passed complete observations for
source, default native and Logos frontend checks: ten direct rule/index/query/identity/fill cases and six LALR/IELR graph
cases. Both collectors compare every complete JSON row against the pinned source
oracle before reporting counts. `effective-config.json` captures tools, input
closure and the scoped verification profile. Six reviewed ledger rows remain
partial; **no complete transition is applied**. Hash defaults, unresolved/nil
values, dynamic objects and larger integer domains prevent broader claims.
Verification eligibility for the declared scope does not assign ported status.

The integration gate additionally checks two complete source boundary observations
from `source-boundaries.jsonl`, paired with two native characterization specs.
Ruby honors a missing-key Hash default and raises on unresolved LHS values;
native optional queries ignore defaults and explicit fill skips unresolved LHS.
For exact bang-query error comparison, collectors pass a symbol subclass with
deterministic display text. Default process-address object displays are not
compared, stripped or normalized.

`generated-execution.json` separately records three source C parses and twelve
native parses across both frontend/generated lexer modes, with full matched stdout.
Copied storage yields 5; index-only selection yields 12; a cloned action and
explicit fresh index fill yield 14. These are excluded from verification counts.
State graph retention after replacing root stores is observed without promising
regeneration from empty stores or invalidation of previously computed artifacts.

`reconciliation.json` retains real native declarations and source-only Ruby
mapping limits; no automatic qualified-owner matching is invented. Bare accessors
have no standalone discovered method IDs. [Phase, gates and next](../../parity/normalized-rule-projections.md).
Archived receipts retain original project identity; fresh stores must reverify.

`logos-update.json` records the targeted main update. All native gates in
`gates.json` ran on that pin. The verification profile captures dependency sources
and the host adapter; `TMPDIR: @cache` resolves to the declared private cache for
C helper compilation. Earlier linker temporary-file errors are tooling failures,
not contract Reds.
