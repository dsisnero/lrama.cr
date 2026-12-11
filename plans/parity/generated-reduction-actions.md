# Generated reduction action selection — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Previous: [state-analysis delta closeout](state-analysis-closeout.md).

## Concrete intake

The current source `Context#compute_yydefact` sorts reductions by Rule ID, visits
later IDs first, and inserts only `selected_look_ahead` tokens. Native
`TableBuilder#compute_yydefact` still visits `state.reduces.reverse_each` and
inserts raw `look_ahead` tokens, although its outer guard tests selected arrays.
State conflict analysis has been ported; the table-construction consumer needs
its own red tests. This is the next runtime/codegen feature, not a reopening of
state conflict selection or resolver behavior.

## Ordered next work

1. Run the AGENTS.md resume gates. Read source/native table construction and
   `lrama/spec/lrama/context_spec.rb` → `compute_yydefact`, including the added
   precedence-discarded, rule-order and duplicate-alternative tests. Source
   `ielr/selected_reduction_lookaheads.y` supplies the first grammar; omit its C
   program scaffolding when building a native fixture and record that boundary.
2. Add a failing native action-cell test for discarded reduction lookaheads,
   then R/R winner order with both declaration orders, shuffled reduction arrays,
   and duplicate empty/nonempty alternatives. Cover LALR and IELR. Preserve
   default reductions, selected shifts and explicit nonassoc error actions.
3. Adapt the existing TableBuilder to selected tokens and Rule-ID order. Keep
   native table encodings and runtime APIs. Do not introduce another table builder.
4. Compare complete decoded terminal-action/goto matrices with the source and
   inspect the raw packed vectors too. State sentinel/index representation
   differences explicitly; do not hide incorrect cells with filtering/sorting.
   Compile and execute generated native parsers on distinguishing accept/reject
   sequences, using both grammar frontends and generated lexer backends as needed.
5. Retain state conflict/aggregation/split regression evidence, run lint, test,
   inventory, build, spec-logos and spec-alys. Update actual Context/TableBuilder
   ledger evidence and plans; commit, pull with rebase, push and verify status.

Source Context token-enum filtering and Output header paths/C formatting belong
to separate native-target decisions; plural native parameters already have
completed evidence. After action selection, inspect remaining runtime/Context
changes, then CLI warnings/IELR reporting. The changed annotation text format and
new `Reporter::Ielr` remain explicitly open in the closeout's carry-forward table.
No complete Context/runtime parity claim, source pin change or dependency update.
