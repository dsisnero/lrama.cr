# Parameterized name-conflict warnings — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Previous: [implicit-empty diagnostics](implicit-empty-warnings.md).

## Intake and scope

Native NameConflicts still embeds `warning:` in the logger message, producing a
doubled rendered prefix. Source emits only the parameterized rule name conflict
message. It collects terminal names and aliases plus nonterminal names, then
checks parameterized definitions in order. Read source
`lrama/lib/lrama/warnings/name_conflicts.rb` and its focused specs, together with
native prepared symbol and parameterized resolver APIs. Existing Set storage
and source definition ordering should suffice; no new symbol resolver is needed.

## Ordered next work

1. Run resume gates. Add source-derived exact message/output cases for terminal,
   alias and nonterminal collisions, no collision, empty parameterized definitions,
   multiple definitions and warning flags. Inspect alias spelling/quoting before
   deciding how its comparison works; preserve raw prepared names.
2. Match full logger text, definition order and duplicate-name behavior while
   retaining flag gating. Native helper boundaries may differ from source helper
   decomposition; map evidence explicitly without changing regex IDs.
3. Compare complete direct and dispatcher outputs in both frontends. Include
   implicit-empty and mixed-reference diagnostics where compatible, plus native
   CLI flag/stderr routing and successful generated parser execution.
4. Retain token/mixed/empty warning regressions, run lint, test, inventory, build,
   spec-logos and spec-alys. Update ledger/plans, commit together, pull with
   rebase, push and verify clean status.

Then inspect remaining changed warning components and richer IELR reporting.
Aggregate Warnings claims remain partial pending those audits. Keep pins,
Set/value-Item choices and regex discovery unchanged; resolver re-audit stays
deferred. Source output remains C; generated execution targets native Crystal.
