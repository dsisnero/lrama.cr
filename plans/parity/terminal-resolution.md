# Terminal declaration resolution — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Declaration parsing/evaluation is complete at its documented boundary. Begin a
new atomic feature here after resuming the gates in AGENTS.md.

## First feature

Audit and port Symbols::Resolver#add_term redeclaration behavior using current
upstream specs and an exact paired Ruby/Crystal probe. Read
lrama/lib/lrama/grammar/symbols/resolver.rb, nearest resolver/parser specs,
src/lrama/grammar/symbols/resolver.cr and Grammar#evaluate_symbol_node first.
Keep one resolver; preserve location-free Symbol::Id identity and pass source
locations separately where diagnostics need them.

1. Capture existing behavior before changes: same ID repeated with/without
   tag, alias and explicit token ID; ID versus alias lookup; conflicting explicit
   IDs on different names; replacement/nonreplacement; declaration order and
   implicit precedence terminals followed by %token. Include direct resolver
   calls and parsed declarations to distinguish parser from resolver behavior.
2. Compare object reuse, term order/count, name/alias/tag/code fields, exception
   type/message/site and mutation after failure. Port upstream assertions early.
   Native currently returns on existing ID without merging metadata and can
   replace an unrelated symbol found by token ID; verify source semantics before
   changing either behavior. Avoid declaring all resolver methods ported.
3. Add source-location propagation from declaration child tokens through
   Grammar#add_term into the resolver if required by the source diagnostics.
   Do not reintroduce location-bearing identity objects or duplicate evaluators.
4. Re-run declaration, raw lowering, action, identity, Counter and precedence
   oracles plus normal lint/test/inventory/build, Logos and Alys. Update only
   supported inventory rows, record remaining differences, commit and sync.

## Following separate features

Character literal/code assignment and collision allocation; precedence ordering
and source freezing semantics; remaining parser diagnostics/constructor-domain
coverage; multiple-param generated APIs. Then state/IELR and output work in
[upstream-upgrade.md](upstream-upgrade.md). Split features around source-backed
behavior, not blanket class signoff. Keep current pins and regex inventory.
