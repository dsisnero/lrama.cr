# Packed bitmap storage — archived experiment

Reverted on 2026-12-05 for the user's runtime-speed/correctness priority.
The current backend is Set(Int32); see [the restoration](bitmap-speed-priority.md).
The following implementation/measurement record describes commit `2e86a4a`,
not the current runtime. Its concrete packed API/specs are recoverable there.

Baseline: ruby/lrama v0.8.0-193-g6e5d75d9
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

At user request, continue the bitmap storage work discussed after iterative
Digraph. This is an explicit replacement of the earlier native Set decision;
completed-feature evidence is retained and the resolver re-audit stays deferred.

`Lrama::Bitmap::Bitmap` is now a growable Array(UInt64)-backed class. It provides
set/test/clear operations (`<<`, `[]`, `[]=`, `includes?`, `delete`, `clear`),
cardinality/emptiness, ascending position enumeration, independent copies and
word-wise union/intersection. Trailing logical zero words are trimmed so equality
and hashes depend only on contents, preserving counterexample Hash lookup.
`Bitmap.any?` snapshots before invoking user predicates, consistent with the
source's immutable integer value even if a caller mutates the native bitmap.

Stdlib BitArray was considered and its packed buffer measured. It has fixed
capacity and lacks our union/intersection/set-position API; a growable word
adapter supports these operations directly without a shard or internal stdlib
access in production code. Every nonnegative Int32 position remains representable;
large highest positions require proportionally large buffers, as with Ruby bits.

## Compatibility and tests

- Existing conversion/predicate specs retain their exact expected memberships,
  negative-constructor behavior, bounds, order and exception assertions. They now
  construct bitmap objects and compare ascending arrays instead of concrete Sets.
- The old native Set insertion-order assertions are deliberately replaced by
  ascending `to_a` expectations; this change is documented in Migration.
- Six new specs cover word boundaries through bit 1000, set/clear/test semantics,
  content hashing after capacity changes, non-aliasing copies/algebra, mutation
  during snapshot predicates, packed SCC propagation and 500 deterministic
  mutation/algebra steps against independent Set storage.
- Parser consumers require no source changes. All JSON, SQL and IELR benchmark
  state/first-set/lookahead fingerprints match the Set baseline at `f8107e9`.
- Lint (157 files), default and Logos suites (913 examples each), build, generated
  lexer integration, Alys, regex inventory, character-code and identity oracles pass.

The seven bitmap inventory rows remain `intentional_divergence`: native objects
and Int32 positions still differ from raw Ruby integer bitsets. Plain Set inputs,
unrelated Set APIs and Set insertion order are no longer provided. Constructors
ignore negative positions; explicit negative mutations raise ArgumentError.
Mutable Hash keys must not be modified while registered, as with the former Sets.

## Measured decision

[Report and reproduction command](../../benchmarks/bitmap_storage.md), with
[all cold/warm samples](../../benchmarks/bitmap_storage_results.json).
A fully populated 1024-bit bitmap owns 208 allocator bytes instead of 12384;
five sparse positions through 1023 grow from 144 to 208 bytes, and a singleton at
100000 grows from 112 to 12576 bytes. JSON/SQL/IELR preparation/state allocations
fall about 3.4%/4.2%/0.3% respectively. Timing is not a general win: the recorded
warm grammar times regress, particularly the small IELR case. Keep those results
visible; this is a dense-storage memory change, not a throughput speedup claim.
Capacity may remain allocated after clearing bits. No hybrid backend is introduced.

Next: resume LALR/IELR implementation from existing upgrade evidence, then
runtime/codegen and reporting in the established order. Keep source/dependency
pins and regex inventory vocabulary unchanged.
