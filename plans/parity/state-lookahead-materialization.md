# State lookahead materialization and cache isolation — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Continue the existing native state engine. [Predecessor origins](ielr-predecessor-origins.md),
[annotation paths](ielr-annotation-paths.md), [transitions](ielr-state-transitions.md)
and [conflicts](state-conflicts.md) are complete at their documented boundaries.

## Ordered implementation

1. Read source `States#bitmap_to_terms` and its nearest specs: source memoizes
   frozen symbol arrays per grammar, including the empty set and reuse across
   lookahead reconstruction. Native conversion currently remaps each Bitmap.
2. Characterize native mutation/ownership boundaries before adding caching.
   Crystal Array(Symbol) is mutable; do not share writable cached results across
   reductions/reporting if a caller can alter another state's lookaheads. Preserve
   source order, grammar isolation and stable bitmap-key contents. Native Bitmap
   is a mutable Set, so it must not become an unprotected mutable cache key.
3. Adapt `direct_read_sets`, `read_sets`, `follow_sets`, `la` and reduction/follow
   consumers only as needed for correct materialization. Preserve native APIs or
   document a deliberate representation boundary with specs; do not add a second
   state engine or replace the established Set bitmap backend.
4. Keep the 28 origin, 26 annotation, 14 transition and 42 conflict comparisons
   green. Verify complete source/native contents and native mutation isolation,
   run required gates, update inventory/main handoff and commit the feature.

Then continue remaining state/CLI/reporting changes in the upgrade order. Runtime
speed and correctness take priority over memory. No source/dependency updates or
parser/regex vocabulary migration are part of this feature. The locked Ruby bundle
currently lacks several gems; focused source tests can run directly with installed
mise Ruby/RSpec and `RUBYLIB=lib:spec`, without changing the reference checkout.
