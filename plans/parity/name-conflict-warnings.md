# Parameterized name-conflict warnings — completed Phase 1 task

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Parent completion: [grammar diagnostics and CLI warning behavior](grammar-diagnostics.md).
This component is part of that completed feature group, not a separate phase.

The collector retains terminal names/aliases and nonterminal names. Definitions
are checked in order; each matching definition warns, including duplicates.
The logger message no longer contains an extra warning prefix. Native private
helper decomposition differs from source, with equivalent shared collector/check
behavior documented in the symbol ledger.

The integrated corpus covers terminal/nonterminal/no/multiple collisions, empty
parameterized definitions, overloads, redefinitions and synthetic terminal-alias
selection. Complete messages and dispatcher output agree with source for both
flags and LALR/IELR; native CLI and generated parser cases cover combined output.
All seven unchanged focused source NameConflicts examples pass within the full
45-example warning suite. See the parent for gates, native boundaries and the
106 library / 34 CLI observations. No separate follow-on message fix is queued.
