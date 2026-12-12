# Implicit-empty warning diagnostics — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Previous: [mixed-reference warnings](mixed-reference-warnings.md).

## Intake and scope

Native ImplicitEmpty currently emits a generic message with an embedded warning
prefix. Source now emits the LHS name, original builder location and highlighted
source via `location.generate_error_message(...).chomp`. Inspect
`lrama/lib/lrama/warnings/implicit_empty.rb` and its focused spec; reuse existing
RuleBuilder LHS/location provenance. Preserve the source builder selection rule
(`builder.rhs.empty?`) rather than deriving emptiness from lowered Rules or
nullable productions. General warning flag behavior remains unchanged.

## Ordered next work

1. Run the resume gates, then characterize full logger messages/output for empty
   alternatives, explicit %empty, comments, multiple productions and midrule-only
   actions. Inspect how explicit %empty changes builder RHS before assuming its
   warning behavior. Include Unicode/tab locations and parameterized expansions
   where supported; keep parser errors separate from successful warnings.
2. Implement original LHS/location diagnostics without changing shared location
   formatting or builder semantics. Preserve logger ownership, message order and
   off/on behavior. Compare complete diagnostics with Ruby in both frontends.
3. Compare dispatcher ordering with token, conflict and mixed-reference warnings.
   Add CLI off/on checks and execute a supported generated empty-rule parser.
4. Run lint, test, inventory, build, spec-logos and spec-alys plus token/mixed
   warning regressions. Update the inventory and plans, commit together, pull
   with rebase, push and verify clean status.

Then inspect remaining changed warning components and richer IELR reporting.
Aggregate Warnings claims remain partial until those components have evidence.
Keep source/dependency pins, Set/value-Item choices and regex discovery unchanged;
resolver re-audit stays deferred.
