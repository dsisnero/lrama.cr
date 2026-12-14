# Generated runtime execution comparison

Recorded 2026-12-13 on Darwin arm64, Crystal 1.22.3 / LLVM 23.1.7, release mode.
Baseline parser loop: `9398dfe`, immediately before the runtime phase. Both loops
use identical generated arithmetic grammar/actions/lexer; only the parser loop
and lifecycle implementation differ. Each parse must return 0 and its semantic
result must equal the sum of its input. No location tracking or hooks are enabled
in this hot-path comparison.

The comparator warms each parser 500 times, then alternates measurement order
across three rounds. Short parses and longer streams distinguish per-parse reset
cost from per-token/reduction work. Raw observations, checksums, allocation counts
and state fingerprints are retained in [the results](runtime_execution_results.json).
Timing ranges and run-to-run variation matter; this is not a universal speed or
memory claim, and the old loop does not provide the repaired error/location APIs.

## Observed warm timings

Milliseconds per complete measured round; parentheses give the three-run range.
Short rounds parse 8 terms 100,000 times; long rounds parse 8,000 terms 100 times.

| Workload | Pre-phase loop | Current loop | Mean change |
| --- | ---: | ---: | ---: |
| short | 839.13 (828.94–858.56) | 831.06 (825.09–836.83) | -0.96% |
| long | 624.18 (623.36–624.76) | 626.09 (620.09–629.36) | +0.31% |

Checksums are 3,600,000 in every round. Allocation totals are effectively unchanged
(about 955.2 MB per short round and 896.1 MB per long round). Current/pre-phase
sample ranges overlap in both workloads; these observations show no material
regression here and do not establish a general speedup. Location tracking was
kept out of the disabled path, including reduction/initial location resets.

## Reproduction

Run from the repository root, with no concurrent Crystal integration target:

```sh
mkdir -p temp/runtime-execution
git show 9398dfe:src/lrama/runtime/parser.cr > temp/runtime-execution/baseline-parser.cr
CRYSTAL_CACHE_DIR="$PWD/.crystal-cache" crystal run scripts/benchmarks/runtime_execution.cr -- temp/runtime-execution/baseline-parser.cr temp/runtime-execution/benchmark.cr
CRYSTAL_CACHE_DIR="$PWD/.crystal-cache" crystal build --release temp/runtime-execution/benchmark.cr -o temp/runtime-execution/benchmark
RUNTIME_BENCH_ITERATIONS=100000 temp/runtime-execution/benchmark > temp/runtime-execution/short.jsonl
RUNTIME_BENCH_TERMS=8000 RUNTIME_BENCH_ITERATIONS=100 temp/runtime-execution/benchmark > temp/runtime-execution/long.jsonl
```

The baseline source is compiled as a separate parser subclass in the same binary,
sharing value/token/location representations and generated grammar with Current.
This controls generated-code and lexer differences; it does not recreate an old
compiler, machine, complete checkout or deployment workload. Checksums must agree
within each workload. Allocation deltas include GC bookkeeping noise.

## State fingerprints

The existing `scripts/benchmarks/bitmap_storage.cr` workload was run against both
an archived pre-phase `9398dfe` tree and the current source, with unchanged
samples/reference/dependencies. Three observations of each JSON/SQL/IELR grammar
agree exactly. Runtime work makes no state-analysis or Set storage change.
JSON/SQL also agree with the historical `f8107e9` Set experiment snapshot. IELR
already differs at `9398dfe`; the historical hash is not the pre-phase baseline.
The results retain the exact pre-phase/current hashes rather than treating that
older difference as a new runtime regression.
