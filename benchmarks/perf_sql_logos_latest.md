Benchmark 1: cat samples/sql_input_big.sql | temp/sql_parser >/dev/null
  Time (mean ± σ):      18.7 ms ±   2.4 ms    [User: 10.4 ms, System: 14.6 ms]
  Range (min … max):    13.6 ms …  25.8 ms    63 runs

Benchmark 2: cat samples/sql_input_big.sql | temp/sql_parser_logos >/dev/null
  Time (mean ± σ):      18.9 ms ±   2.9 ms    [User: 10.7 ms, System: 14.7 ms]
  Range (min … max):    15.2 ms …  32.2 ms    64 runs

Summary
  cat samples/sql_input_big.sql | temp/sql_parser >/dev/null ran
    1.01 ± 0.20 times faster than cat samples/sql_input_big.sql | temp/sql_parser_logos >/dev/null
