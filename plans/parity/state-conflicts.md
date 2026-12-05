# LALR/IELR conflict handling — complete

Baseline: ruby/lrama v0.8.0-193-g6e5d75d9
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

Continued implementation using the existing upgrade evidence and current upstream
`conflict_counts_spec.rb` / `states_spec.rb` cases. No broad re-audit, engine
replacement, bitmap representation change or performance claim is included.

## Implemented behavior

- State counts use distinct lookahead tokens for shift/reduce conflicts, and
  distinct `(token, additional reduction)` pairs for reduce/reduce conflicts.
  Totals sum state counts; reporters and warnings share those values.
- Resolution considers reductions in rule-ID order, stops once a shift is
  discarded and removes earlier unresolved records for that discarded shift.
  Reduce/reduce intersections use selected lookaheads after precedence handling.
- Lookahead/source assignment matches rule IDs, so semantically equal duplicate
  productions retain their own reduction metadata.
- `%expect N` checks final state counts, including after IELR recomputation,
  requiring exactly N shift/reduce and zero reduce/reduce conflicts. Both mismatch
  categories are logged in order. The CLI returns 1 before replacing generated
  parser output; reports are still rendered first, matching upstream ordering.
- The native library raises `States::ConflictError` instead of terminating the
  process via Ruby SystemExit. This intentional divergence lets library callers
  recover; the CLI emits the same error text and failure status.
- A recursive IELR expectation case exposed native `item_lookahead_set` stack
  overflow. The pinned source's iterative dependency collection/evaluation now
  initializes state caches before following predecessor cycles and evaluates
  dependencies in dot-position order. Position-one lookaheads union all relevant
  predecessors. Native Array(Symbol) values and linear transition lookup remain.

## Evidence and reproduction

The original 35 upstream-derived native specs had 31 failures: pair counts,
phantom conflicts after precedence, lost duplicate-rule lookaheads and stale
counts. The initial paired probe subsequently exited 11 with recursive IELR
lookahead stack overflow; that case remains in the shared fixture and native suite.

`make spec-conflicts` compares 42 complete observations (21 cases in both LALR and
IELR) with pinned Ruby in both default and Logos frontends. It compares every
state's conflicts/counts, resolved actions, raw/selected reduction lookaheads,
shift selection, exact report/warning strings and expectation errors/status.
Fixture: `spec/fixtures/conflict_counts/cases.json`; adapters:
`scripts/audit/conflict_counts.{rb,cr}`. Outputs stay in `temp/conflict-counts/`.
Use `RUBY` to select the reference interpreter.

44 native examples additionally cover direct duplicate-rule lookahead sources,
pre-computation queries, final IELR count validation, recursive lookahead evaluation,
CLI output preservation, successful generation, final-IELR `%expect 0`, and warning
routing to the supplied error stream. No assertions were weakened.

Gates: lint (160 files), test and Logos (957 examples each), build, generated lexer
integration, Alys and regex inventory pass. Focused unchanged upstream RSpec
(`conflict_counts_spec.rb`, `states_spec.rb`, example filter `conflict`) passes
51 examples. The main plan retains the other previously established oracle results.

## Remaining scope

Count/report/selection/predicate rows are ported. The two terminating validation
rows are intentional native exception divergences. ID-based assignment and
iterative lookahead rows remain partial for native no-match handling, Array-based
lookaheads, Item value keys and missing indexed/cached source APIs. No complete
state-class or IELR algorithm parity claim is made.

Next: [transition lookup/cache updates](ielr-state-transitions.md), then distinct
contribution paths and annotation propagation from the source delta. Keep the
Set backend and existing source/dependency pins; correctness and runtime are the
priorities, and resolver re-audit remains deferred.
