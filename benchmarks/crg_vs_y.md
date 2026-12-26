# `.crg` vs `.y` generation and runtime benchmark

Recorded 2026-12-25 on Darwin arm64, Crystal 1.22.3 (release mode).
Raw observations are in [the results](crg_vs_y_results.json).

Equivalent arithmetic grammars (LALR/IELR) and a stateful `.crg` lexer
grammar are generated in release mode; each runtime variant warms for 100
parses and runs 3 measured rounds of 3,000 parses (16 terms for stateless, `"foo"+"bar"` for stateful).

## Generation metrics

| Frontend | LR | Mode | States | Table entries | Profile tokens | Source bytes | Generation ms |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| crg | lalr | stateless | 7 | 4 | 4 | 15,126 | 0.992 |
| y | lalr | stateless | 7 | 4 | 4 | 14,006 | 0.407 |
| crg | ielr | stateless | 7 | 4 | 4 | 15,126 | 0.444 |
| y | ielr | stateless | 7 | 4 | 4 | 14,006 | 0.279 |
| crg | lalr | stateful | 11 | 8 | 6 | 21,150 | 0.468 |

## Runtime observations

| Frontend | LR | Backend | Mode | Cold ms | Warm mean ms | Warm mean allocated bytes |
| --- | --- | --- | --- | ---: | ---: | ---: |
| crg | lalr | default | stateless | 26.44 | 24.76 | 57023040 |
| crg | ielr | default | stateless | 23.46 | 22.85 | 57024432 |
| y | lalr | default | stateless | 21.67 | 21.90 | 55537160 |
| y | ielr | default | stateless | 21.45 | 22.46 | 55535360 |
| crg | lalr | logos | stateless | 59.55 | 60.12 | 103872504 |
| crg | ielr | logos | stateless | 61.60 | 67.42 | 103872520 |
| y | lalr | logos | stateless | 80.93 | 81.46 | 102382408 |
| y | ielr | logos | stateless | 77.89 | 67.89 | 102385496 |
| crg | lalr | default | stateful | 11.34 | 12.72 | 17278040 |

All checksums/results matched across rounds. Run-to-run variance is material for
these short rounds; the numbers describe this machine and these grammars rather
than a universal claim. `.y` lexer DSL state rules exist, but state transition
actions such as `begin(STATE_STRING)` are a `.crg` capability, so stateful runtime
is measured for the default-backend `.crg` lexer only.

## Reproduction

```sh
bash scripts/benchmarks/crg_vs_y.sh
```

Override `CRG_VS_Y_ITERATIONS` and `CRG_VS_Y_TERMS` to change the stateless
runtime workload.
