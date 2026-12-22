# Active CLI phase: reset checkpoint

This is an intermediate Green checkpoint, **not phase completion**.
Resume from [the active phase handoff](../../parity/cli-lifecycle-contracts.md#reset-handoff--start-here).
Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

Recorded Reds cover bare/literal define values, the empty-argument nil key,
canonical options/grammar Hash identity, and retained input on parser reuse.
Matching source probes and the 14-example focused Green are archived here.
Four old diagnostics expectations split a comma-containing define into two keys;
those assertions now require the source's complete single literal value.

[Checkpoint gates](gates.json): lint 215 files, default suite 1,594 examples,
14 focused specs and inventory 1,982 rows pass. Ledger revision remains 221 and
no CLI statuses/evidence-completion claims have been applied. The seventeen source
discovery provider warnings remain the known baseline.

Still pending: paired full option/lifecycle collectors, source RSpec, post-change
Logos/full integration, actual CLI and generated execution, complete boundary
records, scoped Porting verify/check/decisions, final phase gates and next steps.
The phase guide lists exact tasks, files, commands, source evidence, compatibility
adapter limits and the unusual retained-file behavior on reused named-STDIN parsing.
