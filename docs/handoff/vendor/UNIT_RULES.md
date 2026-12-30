# Queued U0 unit-rule runtime capability review

Frozen source `15a5a018`; metadata/table acceptance does not implement this opt-in.
Source contracts: `Context#eliminable_unit_rule` / `follow_eliminated_unit_rules`,
`Grammar#eliminate_unit_rules?`, `Command` preserve policy, `Interpreter` and
`template/bison/yacc.c` unit reduction branch. `spec/lrama/context_spec.rb` names
states 1 and 6 and supplies the maintained metadata grammar.

1. Capture Red before implementation: in that grammar, enabling
   `%define lr.eliminate-unit-rules` removes destinations 1 and 6 from Context
   tables; native currently retains them. Explicit source preserve mode restores
   all reductions. Characterize absent/empty/true/false/invalid values and the
   preserve override separately, including validation timing.
2. Define native policy before redirecting any tables. Native default reductions
   can convert value types and invoke location/hook/recovery behavior even when
   source `token_code` is nil. Classification (`yyunit`) alone does not prove
   such reductions can be skipped. Source Interpreter preserves reductions for
   CST/trace; native consumers likewise need explicit preservation where required.
3. Integrate low-level tables and real emitted parsers together: chained unit
   rules, explicit/empty actions as barriers, states with competing shifts,
   nullable/recursive rules, default errors and nonassoc, LALR/IELR, retention,
   typed conversion/nominal values, locations, hook counts, parser reuse and
   recovery/LAC boundaries supported on main. Compare source C at its supported
   boundary. Do not transplant optimized tables into the old runtime unchecked.
4. Preserve source/native metadata, normal/frontend/report/table/CLI/parameter/
   typed/stdlib gates, isolated SQLite inventory and build; record native limits.
   If the optimization stays source-only, retain that explicit classification in
   the reviewed migration rather than carrying a completion claim.
5. Complete U0's remaining lexer and full identity/delta review, real migration
   and main qualification before forward integration. A bounded table corpus
   does not complete vendor/ledger migration or main qualification.
