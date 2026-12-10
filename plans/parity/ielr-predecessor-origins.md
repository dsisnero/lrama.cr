# IELR predecessor origins and dependency construction — complete

Baseline: ruby/lrama v0.8.0-193-g6e5d75d9
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

Ported memoized origin traversal into the existing native engine. Correctness and
runtime remain the priorities; Set bitmap storage and source/dependency pins stay
unchanged. [Annotation paths](ielr-annotation-paths.md),
[transitions](ielr-state-transitions.md) and [conflicts](state-conflicts.md) retain
their existing evidence.

## Implemented behavior

- `item_origins` uses the source's explicit stack and memoizes intermediate and
  empty results. It flattens predecessor results in reverse depth-first order,
  removing duplicate state/item origins without recursion.
- `predecessor_dependencies` requires a positive dot position, a matching next
  symbol and a nullable suffix, then reuses origins and deduplicates resulting
  gotos in first-occurrence order.
- Relation construction shares one origin cache across all state/goto queries.
  A new construction gets a fresh cache before splitting can change predecessors;
  internal/predecessor relation concatenation retains source order.
- Nonterminal transition enumeration is memoized in state/action order, invalidated
  before LR0 construction and after splitting, including earlier empty queries.
- Native `ItemOriginKey` stores State/Item references, compares State identity
  independently of its display ID, and hashes identity plus native rule-ID/dot
  values. Distinct same-ID State objects remain distinct origins and cache keys.

## Evidence and gates

The initial source-derived convergence spec failed before implementation, returning
`[2, 1, 2, 1]` instead of `[2, 1]`. Twelve native examples now pass in
`spec/item_origins_spec.cr` with fixtures in `spec/support/item_origins.cr`.
They cover order/deduplication, memoized result-array identity, empty results,
fresh reconstruction after graph changes, positive-dot/suffix filters, same-ID
State identity, a 2,000-position chain, 21 converging layers, shared pass caches
and nonterminal-list lifecycle through actual IELR splitting.

`make spec-origins` compares 28 complete observations with pinned Ruby in both
frontends. Eight API/cache sequences plus twenty pre/post-split observations from
ten existing annotation fixtures include every kernel's ordered origins, complete
ordered goto relations, transition/reduction rows, conflict counts and nonterminal
enumeration. No differing result is filtered. Adapters:
`scripts/audit/item_origins.{rb,cr}`; scratch: `temp/item-origins/`.
Existing 26 annotation, 14 transition and 42 conflict observations remain green.

Final native gates pass: lint (165 files), default and Logos specs (1,013 each),
build, generated lexer integration, Alys and regex inventory.
No throughput number is claimed; query counters characterize cache reuse.

The unchanged upstream predecessor-dependency/nonterminal-list tests pass eight
examples using installed mise Ruby/RSpec directly with `RUBYLIB=lib:spec`.
`bundle exec` could not start because the locked rdoc/rexml/rbs-inline/psych/prism/
terminal-table gems are absent. No source or dependency lockfile was changed.
This is focused direct-test evidence, not a successful locked/full upstream run.

## Native boundaries and next work

Origin keys retain native Item value semantics (rule ID/dot) rather than Ruby
Item identity. The public cache is a typed Hash keyed by `ItemOriginKey`; callers
must keep rule IDs and predecessor relationships fixed during its lifetime.
Absent origin gotos still compact out of the typed native result rather than
Ruby's possible nil entries. These boundaries keep affected rows partial.
State enumeration caches follow construction/splitting lifetime, not arbitrary
external mutation of the exposed state/transition arrays, as in the source.

Next: [lookahead materialization and cache isolation](state-lookahead-materialization.md),
then remaining state/runtime/reporting work. Do not repeat completed re-audits.
