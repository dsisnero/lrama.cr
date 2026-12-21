# Declaration syntax and consumer evidence

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Complete-port goal remains active.

The three Red files preserve bare-intake rejection, expanded declaration errors
(58 failed assertions plus one empty-define parse error), and six nested-consumer
failures. Green records retain the focused first fix and all 109 final cases.
Spec/compiler setup failures and invalid generated-language fixture setup are not
counted as Red evidence. Feature-flag input ordering changed to accepted source
syntax while preserving every assertion.

Verification counts 108 exact message/success-state observations per source/native/
Logos check. Ten successes include node sites, declaration effects, prepared rules
and twenty LALR/IELR kernel/transition/reduction/lookahead/default snapshots. The
98 exceptions also have full per-language class/message fixtures, checked during
verification: source Racc::ParseError and native ParseError remain a visible boundary.
Effective configuration fingerprints the actual tools, source/dependencies,
implementation, policy, tests, fixtures and checks. Eligibility does not apply a
ported completion; all three reviewed parser rows remain partial.

Generated/CLI evidence records 106 shared complete outcomes per frontend, plus two
full C-versus-Crystal parameter-language CLI boundaries in separate fixtures. One
source C and four native executions across frontend/generated lexer modes produce
value 14/status 0. These outcomes are separate from direct verification counts.
Gate and native reconciliation receipts retain actual tool results and the existing
17 source test-provider warning baseline. Ruby discovery is source-only, and the
native parser replaces the Racc callback/signature rather than claiming that callable.

See [phase scope and next step](../../parity/declaration-syntax-errors.md).
