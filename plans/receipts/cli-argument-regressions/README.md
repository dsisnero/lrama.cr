# CLI argument regression repair evidence

Pinned source: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

[Phase and next review](../../parity/cli-argument-regressions.md) explain the
contracts, implementation, boundaries and exact qualification scope.

- [Red](red.txt): 20 examples, four failures and three null-byte errors before
  production changes. [Green](green.txt): the same 20 examples pass afterward.
- [Verification](verify-parse.json) and [eligibility check](check-parse.json):
  55 source, 55 native and 55 Logos complete shared records pass. Fifteen separate
  backend-specific error/default records are checked by the integration gate;
  they are not counted in shared parity verification.
- [Effective profile](effective-config.json), [structural reconciliation](reconciliation.json)
  and [gate log hashes/counts](gates.json) retain the verification context.
- [Parse row update](update-parse.json) and [parser row update](update-parse-by.json)
  advance revision 2079 to 2081. Both rows remain partial. Ledger counts stay
  244 ported / 1,449 partial / 248 intentional divergence / 41 skipped / 0 missing.

The review independently reran the gates listed in the phase guide. Other
historical acceptance receipts remain historical; this repair does not certify
all residual API classifications or the whole-port completion claim.
