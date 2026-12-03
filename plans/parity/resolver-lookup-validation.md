# Resolver lookup and validation — deferred re-audit

Deferred at user request on 2026-12-03: use existing evidence and continue actual
porting. This intake remains available; it is not the next implementation task.
Destructor priority was ported separately in [destructor binding](destructor-binding.md).

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Resume AGENTS.md gates before beginning a separate atomic feature.

## Start here after reset

1. Read plans/parity.md → Where we are, inspect git status/log, then run
   `make inventory-preflight`, `make lint`, `make test`, `make inventory`.
   Compare with the recorded baseline; no dependency/vendor update is needed.
2. Read only the two resolver implementations, spec/grammar_symbols_spec.cr,
   and the nearest source specs. Keep completed feature pages closed unless a
   specific regression needs their evidence.
3. Build a durable paired fixture/probe and failing native specs for these
   first cases: same Id lookup retains Symbol identity; string-name versus alias
   lookup; absent optional/bang lookup with and without a location; lookup after
   adding a term/nonterminal to an already warmed symbols cache. Extend to the
   ordered validation cases below once that foundation is reproducible.

No resolver fix or new failing runtime reproduction has been established yet.
Do not delete validate_symbols! based on inspection alone. Preserve the source
pin, regex IDs, shard.override.yml and current native Rule/default/hash decisions.
The preceding feature is committed and pushed as acb0e6a; there is no unfinished
implementation to recover from temp/ or chat history.

## Source-backed intake

Terminal redeclaration, identity/location and character/code allocation already
have scoped evidence. The remaining public lookup and validation contracts need
current-baseline characterizations. Read both grammar/symbols/resolver files and
spec/grammar_symbols_spec.cr plus nearest lrama/spec/lrama/grammar specs.

Inspection shows source validate! calls number uniqueness then alias uniqueness;
native adds validate_symbols!, an ASCII character check retained from an older
frontend. Establish which public/parser inputs can reach this extra check before
changing it. Current lookup APIs include optional/bang string/Id lookups, aliases,
token codes and number-index checks; native also accepts lexer tokens and Int32
numbers. These are inspected boundaries, not completed behavioral evidence.

## Ordered work

1. Build paired direct sequences for absent/present string/Id/alias lookups,
   repeated lookups after cache changes, token IDs and number boundaries. Retain
   identity/order and full diagnostic output. Separate native extension inputs.
2. Characterize duplicate numbers (including nil), aliases (including empty and
   nil), combined failures and validation ordering. Include direct symbols and
   parsed/numbered grammars. Determine whether native ASCII validation rejects
   source-supported runtime input or is redundant after character allocation.
3. Ruby/Crystal default object inspection differs; record raw diagnostics and
   distinguish stable messages from embedded inspection text. Do not filter away
   failed cases or claim full diagnostic parity from matching error prefixes.
   Decide and document any native diagnostic format explicitly before changing it.
4. Fix demonstrated supported-domain gaps, preserve existing terminal/character/
   Id-location oracles and generated programs, then run required gates and all
   scoped oracles. Refresh inventory/main handoff, commit and sync.
5. Continue remaining resolver/query/collection audits, then bitmap any?, Digraph
   and LALR/IELR state work. Keep source and dependency pins unchanged.
