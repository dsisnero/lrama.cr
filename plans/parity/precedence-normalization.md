# Precedence normalization and collection contracts — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Resume the AGENTS.md gates before starting this separate atomic feature.

## First feature

Read current Grammar#prepare/#sort_precedence, Precedence fields, relevant
parser/grammar specs and native counterparts. Constructor and directive-rank
contracts already have paired oracles; preserve those and current code allocation.

1. Characterize precedence normalization through both parsed grammars and manual
   metadata: declaration order versus symbol-number order, mixed tag groups,
   multiple precedence declarations for a symbol, explicit symbol numbering and
   missing/uninitialized symbol/number inputs. Compare both results and the phase
   of errors; do not use native nil-to-zero fallbacks as expected behavior.
2. Observe collection identity and mutability before/after prepare. Upstream
   sorts and freezes precedences. Crystal exposes a mutable Array; choose a
   documented native collection contract based on actual callers and compiler
   capabilities. Do not claim freezing parity from value equality or create a
   second canonical collection solely to hide mutations. Keep unsupported Ruby
   dynamic-object inputs explicit rather than weakening the source oracle.
3. Port failing source-backed specs, then fix coherent ordering/normalization
   behavior in the existing Grammar. Keep any unavoidable mutability divergence
   explicit in the ledger and plan; do not promote entire Grammar/Parser rows.
4. Run lint/test/inventory/build, all scoped oracles, Logos and Alys plus relevant
   source specs. Update the handoff, commit and sync before another feature.

## Following work

Remaining parser diagnostics and typed constructor/Rule collection contracts;
plural-param generated APIs; then state/Digraph/IELR and CLI/reporting from
upstream-upgrade.md. Reference/dependency updates are not resume prerequisites.
