# Resolver destructor binding — complete

Baseline: ruby/lrama v0.8.0-193-g6e5d75d9
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

Continued actual porting from the existing source/tests at user request; broader
resolver lookup/validation re-audit is deferred without changing its prior claims.

The current source resolver stores the last matching identifier destructor and
applies it after processing tag matches. The native resolver previously assigned
both immediately, so a later `%destructor ... <tag>` overwrote a named terminal
or nonterminal destructor. `fill_destructor` now follows the source algorithm.

Eight native specs in `spec/grammar_destructor_spec.cr` cover both declaration
orders, terminals/nonterminals, last declaration within each priority, untyped
and unmatched symbols, aliases and non-identifier identities, repeated batches,
and failure before a pending named binding is committed. Two specs exercise the
parser-to-prepare path. Before the fix, three of the initial seven specs failed,
including a parsed grammar selecting `tagged();` instead of `named();`.

Upstream's existing resolver specs are the contract, including both orders of
named/tag binding. The unchanged source resolver suite passes 36 examples.
Native lint (155 files), test (897 examples), build, both grammar frontends,
generated Logos lexer integration, Alys integration and regex inventory pass.

No new divergence is introduced. Unknown-selector errors retain native object
inspection; this feature implements binding metadata during grammar preparation,
not runtime execution of C destructor bodies. The wider resolver class stays
partial. The ledger marks only `fill_destructor` ported.

Next: implement the missing `Bitmap.any?` API in the established Set representation,
then continue state analysis in the upgrade plan. Preserve prior parity evidence,
reference/dependency pins and regex vocabulary.
