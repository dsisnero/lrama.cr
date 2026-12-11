# State lookahead materialization and cache isolation — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Completed 2026-12-10. Next: [bitmap flow between IELR follow passes](ielr-follow-bitmaps.md).

## Contract and implementation

`States#bitmap_to_terms` memoizes symbol resolution per States/grammar instance,
including the empty set, and retains its cache when lookaheads are rebuilt.
Symbol order is ascending bitmap position; returned elements preserve grammar
Symbol identity. No second state engine or bitmap backend was introduced.

Ruby keys the cache by immutable arbitrary-precision integers and shares frozen
arrays. Native Bitmap is a mutable Set(Int32), and existing public projections,
reductions and IELR follow maps expose writable Array(Symbol) values. The native
cache therefore uses a fresh sorted position array as its private key and keeps
its symbol array private. Every conversion returns a shallow copy. Equal bitmap
contents reuse symbol resolution even if Set insertion order differs. Mutating
an input Set, a projection, a reduction, or a follow array cannot corrupt cached
keys or values. The grammar Symbols themselves remain shared intentionally.

This is a deliberate native API divergence: returned arrays stay mutable and do
not have Ruby's frozen-array identity/rejection behavior. The cache belongs to a
States instance over its prepared grammar; mutating that grammar's symbol-number
mapping after constructing states is outside this lifecycle. Sorting, key arrays
and returned array copies still allocate; no runtime speedup is claimed.

All existing conversion consumers use this ownership boundary without changes:
`direct_read_sets`, `read_sets`, `follow_sets`, `la`, reduction lookaheads,
`always_follows` and `goto_follows`. The latter two remain native arrays rather
than Ruby integer bitmaps; [direct bitmap flow](ielr-follow-bitmaps.md) is complete.

## Evidence

- `spec/state_materialization_spec.cr`: seven cases cover source order and Symbol
  identity, empty conversions, separate grammars, input bitmap mutation/restoration,
  caller mutation, lookahead reconstruction, and reduction/IELR follow ownership.
  Private cache object IDs establish reuse across equal contents and rebuilding;
  public results cannot mutate the cached arrays.
- `make spec-materialization`: 14 complete snapshots from all seven existing
  transition fixtures, before and after lookahead reconstruction, match Ruby in
  both grammar frontends. Snapshots contain every direct/read/follow/LA row,
  reduction lookahead and live-transition always/goto-follow value. Follow
  bitmaps are projected to ordered positions solely for representation comparison.
  Absent live-transition follow metadata is emitted as null in both languages;
  Ruby can store nil entries where native maps omit them. This does not sign off
  whole-map key presence or arbitrary stale handles.
- Ruby `states_spec.rb --example bitmap_to_terms`: four unchanged examples pass
  under installed mise Ruby/RSpec with `RUBYLIB=lib:spec` and isolated Git config.
  The locked bundle still lacks gems; this is a focused run, not a full bundle run.
- Required gates: lint (167 files), default specs (1,020 examples), regex inventory
  (1,294 declarations / 453 test rows), build, generated Logos integration and
  Alys pass. The 28 origins, 26 annotations, 14 transitions and 42 conflicts
  complete paired observations remain green in both frontends.

Reproduce the focused source tests without dependency changes:

```bash
cd lrama
GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 RUBYLIB=lib:spec \
  PATH="$HOME/.local/share/mise/installs/ruby/latest/bin:$PATH" \
  rspec spec/lrama/states_spec.rb --example bitmap_to_terms
```

Reference checkouts, dependency pins and regex discovery vocabulary are unchanged.
