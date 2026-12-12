# Generated reduction action selection — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Completed 2026-12-11. Previous: [state closeout](state-analysis-closeout.md).
Next completed feature: [token redeclaration warnings](token-redeclaration-warnings.md).

## Behavior and implementation

`TableBuilder#compute_yydefact` now visits reductions in descending Rule-ID order
and inserts only `selected_look_ahead` tokens. Thus an earlier rule wins an R/R
cell even if the state's reduction array was reordered, and a precedence-discarded
reduction cannot reclaim a token. The sort uses a new array; paired snapshots
also retain each state's original raw/selected reduction rows and ordering.
Selected shifts, nonassoc error actions, default-reduction removal and the rest
of the established packing/runtime APIs are unchanged.

Before the fix, the 32 native cases had ten failures: wrong R/R winners in the
normal or reversed storage order, duplicate-alternative winners after reversal,
and discarded empty reductions replacing selected reductions on the same token.
All 32 pass after the scoped loop change. State conflict computation itself was
not changed or replaced.

## Complete table and execution evidence

`make spec-table-actions` compares 32 complete observations with Ruby in both
grammar frontends: eight grammars × LALR/IELR × original/reversed reduction arrays.
Cases include precedence-discarded tokens, both R/R declaration orders, duplicate
empty/nonempty alternatives, nonassoc, default reductions and unresolved shifts.
Each snapshot contains every decoded terminal-action and nonterminal-goto cell,
all raw vectors (`yypact`, `yypgoto`, `yydefact`, `yydefgoto`, `yytable`, `yycheck`,
`yyr1`, `yyr2`), last-index/error/base sentinels/final state, ordered reduction
metadata and distinguishing input outcomes. No cell is filtered or sorted away.

Ruby uses negative infinity internally while native construction uses Int32
sentinels. Both replace those placeholders with finite wire values during packing;
all emitted vectors/sentinels agree exactly on these fixtures. No normalization
or ignored packing discrepancy is required. Wider numeric/malformed-state domains
and broader Context APIs remain outside this scoped method signoff.

The source probe independently checks the fixture's explicit accept/reject
expectations with a bounded table interpreter. The native generator emits 32
parser classes into a scratch program, which is compiled and executed separately
for each grammar frontend. All 108 input cases per frontend match the source
outcomes. This exercises actual `Runtime::Parser` execution beyond the shared
matrix decoder. A small ASCII character-stream Runtime::Lexer adapter supplies
internal token numbers; no C lexer or generated-lexer-specific claim is made.
The normal generated Logos integration is retained separately in required gates.

The selected-reduction grammar preserves the production/precedence topology of
source `ielr/selected_reduction_lookaheads.y`; C API/provides/location/expect wrapper
and program scaffolding are omitted. Source Context's 12 unchanged
`compute_yydefact` examples pass directly with installed mise Ruby/RSpec and the
isolated Git/`RUBYLIB=lib:spec` environment documented in
[materialization evidence](state-lookahead-materialization.md). These source tests
retain their original assertions; the locked full bundle still lacks gems.

## Gates and remaining scope

Lint (178 files), default/Logos specs (1,083 each), regex inventory (1,294
declarations / 453 test rows), build, generated Logos integration and Alys pass.
The 42 conflict, 42 aggregation and 14 transition/split observations remain green
in both frontends. Reference/dependency pins, source tests, Set storage, Item value
semantics and regex discovery vocabulary are unchanged. No runtime speedup is
claimed. `Context#compute_yydefact` maps to this native TableBuilder method; other
Context methods/class-level parity are not newly promoted.

Source Context's other changed surface is C-identifier token-enum filtering;
source Output changes include C header paths/enum formatting and plural parameters.
Native target decisions remain explicit and plural native parameters already have
[completed evidence](generator-params.md). Continue with CLI warnings, then mixed
references and richer IELR reporting, retaining the closeout's reporting boundaries.
