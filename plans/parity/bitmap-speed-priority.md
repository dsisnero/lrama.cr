# Restore bitmap runtime baseline — complete

2026-12-05. Baseline: ruby/lrama v0.8.0-193-g6e5d75d9
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

The user prioritizes fast, correct implementation over memory. Restore the
existing Set(Int32) backend from `f8107e9`, rather than retain the packed-word
experiment for its dense-memory benefit. This removes the new production bitmap
class and uses the standard library's established Set implementation directly.
`Bitmap.any?` and the iterative Digraph/destructor ports remain intact.

The [recorded four-run release measurements](../../benchmarks/bitmap_storage.md)
cover 1,000 bitmap constructions per micro case and 50 grammar preparation/state
computations per grammar case, with the first run excluded from warm means.
Set/packed warm grammar totals were JSON 2.539/2.630 ms, SQL 22.294/23.356 ms and
IELR 2.404/3.131 ms. These small, fixture-specific timings do not establish a
universal winner, but they do not justify packed storage as a runtime optimization.
State/first-set/lookahead fingerprints match for both backends. Dense packed
storage remains much smaller; that is not the current acceptance criterion.

## Retained contracts

The storage specs are renamed to `spec/bitmap_storage_spec.cr` and use the bitmap
facade for ascending conversion and Set's `<<`, `delete`, `includes?`, `clear`,
`dup`, union and intersection. Content-hash lookup, copy independence, predicate
snapshot mutation and shared Digraph component results remain asserted.
The 500-step mutation/algebra check now uses an independent Boolean-array model,
so restoring Set does not reduce it to comparing the implementation with itself.
All upstream conversion/predicate expectations remain in `spec/bitmap_spec.cr`.
The experimental packed Boolean index API is explicitly retired in Migration.

Seven bitmap inventory rows retain `intentional_divergence` for native Set
objects and Int32 positions instead of Ruby integer bitsets. No upstream pin,
dependency, parser vocabulary or broader parity claim changes.

Lint (157 files), default and Logos specs (913 examples each), build, generated
lexer integration, Alys and regex inventory pass. The benchmark runner is updated
to archive both historical backends, including the memory probe's packed source
context, so the rejected experiment remains reproducible after restoration.

Next: continue LALR/IELR porting using existing evidence. Accept optimizations for
correctness and demonstrated runtime benefit on relevant workloads; keep memory
work secondary unless it blocks those goals. Resolver re-audit remains deferred.
