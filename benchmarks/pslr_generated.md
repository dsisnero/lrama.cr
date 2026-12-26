# Generated PSLR parser size and runtime benchmark

Recorded 2026-12-25 on Darwin arm64, Crystal 1.22.3 (release mode).
Raw observations are in [the results](pslr_generated_results.json).

This benchmark generates native Crystal parsers from `.crg` grammars for
`lalr`, `ielr` and `pslr` and compares generated source size/table metadata
(`mixed_context` fixture) plus parse throughput on an identical 16-term
arithmetic grammar. Arithmetic loops warm each parser for 100 parses and then
alternate 3 measured rounds of 2,000 parses.

## Generated size and table metrics

| Scenario | LR type | States | Packed table entries | Profile tokens | Scanner cells | Fallback cells | Source bytes |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| mixed_context | lalr | 23 | 16 | 14 | 0 | 0 | 29,464 |
| mixed_context | ielr | 23 | 16 | 14 | 0 | 0 | 29,464 |
| mixed_context | pslr | 26 | 23 | 60 | 71 | 11 | 34,161 |
| arithmetic | lalr | 7 | 4 | 4 | 0 | 0 | 15,160 |
| arithmetic | ielr | 7 | 4 | 4 | 0 | 0 | 15,160 |
| arithmetic | pslr | 7 | 4 | 9 | 12 | 3 | 17,680 |

PSLR adds three split states, 11 table entries, 46 profile tokens and scanner
row/fallback cells to the mixed-context fixture. The arithmetic grammar shares
parser tables across all three algorithms and differs mainly in its scanner
rows and profile metadata (+16.6% source bytes over LALR/IELR).

## Arithmetic parse runtime (16 terms, 2,000 parses)

| Variant | Cold ms | Warm mean ms | Warm mean allocated bytes |
| --- | ---: | ---: | ---: |
| lalr | 19.43 | 13.84 | 38,016,216 |
| ielr | 13.34 | 12.72 | 38,018,216 |
| pslr | 13.63 | 16.85 | 38,113,864 |

Checksums are 272,000 in every round. Run-to-run variation is material for the
small rounds; these numbers are observations, not a general speed claim. PSLR
allocates modestly more per parse due to scanner accept-row lookups and
profile-aware scanning.

## Reproduction

```sh
bash scripts/benchmarks/pslr_generated.sh
```

The script regenerates sources under `temp/pslr-generated-benchmark` and prints
one JSON record per generation metric and parse round. Override
`PSLR_BENCH_ITERATIONS` and `PSLR_BENCH_TERMS` to change the runtime workload.
