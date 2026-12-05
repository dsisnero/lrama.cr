# Bitmap predicate iteration — complete

Storage note: the [packed bitmap experiment](packed-bitmaps.md) was later
[reverted for runtime priority](bitmap-speed-priority.md). The current backend
is again Set(Int32); predicate behavior is preserved throughout.

Baseline: ruby/lrama v0.8.0-193-g6e5d75d9
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

Implemented the missing `Lrama::Bitmap.any?` API over the established Set(Int32)
representation. It takes an ordered snapshot using `to_array` and delegates to
Crystal's short-circuiting `Enumerable#any?`. It visits set positions in ascending
order, returns false without yielding for empty input, stops at the first truthy
predicate result, and propagates predicate exceptions. The input Set is unchanged.

Three current upstream `.any?` examples are ported in `spec/bitmap_spec.cr`:
empty input, matching at bit 64 before bit 130, and visiting all nonmatching bits.
An additional native case covers non-Boolean truthiness and exceptions. Before
implementation these specs fail to compile because `Bitmap.any?` is absent.
The focused native suite passes 12 examples; unchanged Ruby Bitmap RSpec passes
nine. Native lint (155 files), test (901 examples) and regex inventory pass.

Intentional representation divergence remains: native callers pass Set(Int32)
bit positions, not Ruby integer bitsets; unbounded indices are unsupported.
The new inventory row therefore uses `intentional_divergence`, consistent with
the existing bitmap rows. No state representation migration is included.

Next: port Digraph's iterative traversal frames from the pinned source, retaining
attribute union order and SCC propagation, with its existing deep-chain/cycle
specs. LALR/IELR work follows in the upgrade plan's order.
