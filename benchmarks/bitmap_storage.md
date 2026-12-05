# Packed bitmap storage measurements

**Current decision (2026-12-05): restore Set(Int32).** Runtime speed and
correctness take priority over memory; the packed experiment did not establish
a grammar runtime win. Keep these results as evidence, not a recommendation
to adopt the packed backend. See [restoration](../plans/parity/bitmap-speed-priority.md).

Measured 2026-12-03 on Darwin arm64, Crystal 1.22.3 / LLVM 23.1.7.
Baseline: `f8107e9` (`Set(Int32)`); comparison: growable packed UInt64 words.
No new dependencies. [Raw samples](bitmap_storage_results.json) retain all runs.

## Reproduce

```bash
bash scripts/benchmarks/bitmap_storage.sh
```

The runner now archives baseline `f8107e9` and packed comparison `2e86a4a`
`src/` trees into `temp/bitmap-storage/`, builds both in release mode with the
same current harness and installed lockfile, then verifies matching
checksums/state fingerprints. The memory probe compiles within the packed
snapshot; it does not require the current runtime to use packed storage. It does not
checkout or modify the working tree's source. Controls: `BITMAP_RUNS=4`,
`BITMAP_COUNT=1000`, `BITMAP_GRAMMAR_ITERATIONS=50`, and
`BITMAP_BASELINE_REF=f8107e9`, `BITMAP_COMPARISON_REF=2e86a4a`. One worker; no concurrency or Alys tracing.
Run zero is cold and excluded from the mean of three warm runs.

Micro rows construct and retain 1,000 bitmaps. Dense input contains positions
0..1023; sparse input contains five positions through 1023; the singleton input
contains only position 100,000. Construction allocations include growth and
container setup. The checksum is consumed outside the measured region.

Grammar rows measure 50 fresh `prepare`/`validate!`/state computations per run;
IELR also runs `compute_ielr`. Parsing, explicit pre-iteration GC and snapshot
serialization are excluded from timing/allocation deltas. Allocated bytes come
from `GC.stats.total_bytes`, not live heap or process RSS. Fingerprints include
all symbol first sets, state kernels, reduce lookaheads and final lookahead maps.
Every repeat and both backends agree for JSON, SQL and IELR fixtures.

## Retained storage

The memory probe sums Boehm allocator block sizes owned by each container,
including the Set's Hash/entry/index buffers or the packed class/Array/buffer.
It excludes common outer retention storage, shared metadata and GC bookkeeping.
The BitArray column counts its buffer only, not an adapter implementing our API.

| Input | Set bytes | Packed bytes | BitArray buffer bytes |
| --- | ---: | ---: | ---: |
| 1,024 set bits | 12,384 | 208 | 144 |
| Five bits through position 1,023 | 144 | 208 | 144 |
| One bit at position 100,000 | 112 | 12,576 | 12,512 |

Dense retained storage falls by 98.3% (59.5x smaller). Sparse storage regresses:
five positions need 44% more space; a single very high position needs about
112x more space. Packed storage scales with the highest position, not cardinality.
Growable Array capacity may remain allocated after bits are cleared.

## Cold and warm observations

Grammar row totals below cover **50 computations**, not one. Micro row totals
cover **1,000 bitmap constructions**. Cold here is the first measured workload
run inside the executable, not compiler time or end-to-end command startup.

| Backend | Scenario | Cold ms | Warm mean ms | Warm mean allocated bytes |
| --- | --- | ---: | ---: | ---: |
| set | dense1024 | 11.197 | 7.984 | 24936219 |
| set | sparse1024 | 0.042 | 0.041 | 201840 |
| set | singleton100000 | 0.012 | 0.012 | 119189 |
| set | samples/json.y | 3.223 | 2.539 | 10489456 |
| set | samples/sql.y | 22.856 | 22.294 | 33586613 |
| set | lrama/spec/fixtures/integration/ielr.y | 2.776 | 2.404 | 10122779 |
| packed | dense1024 | 3.839 | 3.256 | 215136 |
| packed | sparse1024 | 0.030 | 0.030 | 215915 |
| packed | singleton100000 | 2.436 | 0.503 | 12582725 |
| packed | samples/json.y | 3.637 | 2.630 | 10135899 |
| packed | samples/sql.y | 22.203 | 23.356 | 32187291 |
| packed | lrama/spec/fixtures/integration/ielr.y | 3.033 | 3.131 | 10096917 |

## Original memory-focused decision (superseded)

The original decision was to keep packed storage for the requested dense bitmap representation and word-wise
union/intersection. JSON preparation/state allocations decrease 3.4%, SQL 4.2%,
and the small IELR fixture 0.3%. These are fixture-specific allocation deltas,
not whole-application resident memory savings.

There is no general throughput win: warm JSON time increases about 3.6%, SQL
4.8%, and the small IELR fixture about 30% in this run. Dense construction is
faster, while very sparse high-index construction is much slower. Absolute
state-computation times are small; retain the cold/warm measurements rather than
claiming a universal speedup. A future sparse/high-index workload may justify a
hybrid backend, but none is introduced here.

Stdlib BitArray was considered and its buffer measured. Its fixed capacity,
Boolean enumeration and missing union/intersection operators still require an
adapter. The selected Array(UInt64) backend directly supports growth, word-wise
algebra and ascending set-position iteration, including every nonnegative Int32
position without BitArray's Int32 bit-count boundary. Raw Ruby integer bitmaps
and arbitrary-size indices remain outside the native API.
