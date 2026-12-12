# Mixed-reference warnings — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Previous: [token redeclaration warnings](token-redeclaration-warnings.md).

## Intake

Source `Warnings::MixedReferences` classifies existing action Reference objects
and groups usage by `rule.original_rule || rule`, warning once when positional
and named references coexist. It supports semantic values, locations and index
references; special LHS spellings (`$$`, `$<tag>$`, `@$`, `$:$`) do not count as
named usage. Native Reference/UserCode/Rule provenance and resolved `as_comment`
APIs already exist; native Warnings has no MixedReferences component yet.

## Ordered next work

1. Run AGENTS.md's resume gates. Read source `warnings/mixed_references.rb` and
   relevant `warnings_spec.rb` cases; inspect native Reference fields, UserCode
   references, Rule original-rule links and comment rendering before designing
   grouping. Reuse existing reference parsing; do not rescan raw actions by regex.
2. Add source-derived cases for positional-only/named-only/mixed usage, named LHS
   aliases versus special LHS references, tags, locations and index references.
   Cover midrule actions grouped with their original production, one warning per
   production and distinct equal-valued Rules. Source Hash identity and native
   Rule value equality must not accidentally merge separate warning groups.
3. Implement classification/grouping with the general warnings flag respected.
   Preserve reference objects/spans and prepared grammar contents. Compare full
   warning text and order in both frontends, including quoted/comment exclusions
   already handled by the reference parser and alias normalization after binding.
4. Wire after implicit-empty warnings and before name conflicts, matching source.
   Verify supplied logger routing and CLI off/on behavior while retaining the
   independently enabled token redeclaration warning. Exercise successful native
   generation using supported action syntax; C output remains outside the target.
5. Retain token warning, Rule-value and action-reference/quoting regressions as
   relevant. Run lint, test, inventory, build, spec-logos and spec-alys; update
   ledger and plans, commit, pull with rebase, push and verify status.

Then inspect remaining changed warning components and richer IELR reporting.
Annotation textual formatting/bindings remain explicit in the state closeout.
Keep source/dependency pins, Set/value-Item choices and regex discovery unchanged;
resolver re-audit stays deferred. No complete Warnings-class parity claim yet.
