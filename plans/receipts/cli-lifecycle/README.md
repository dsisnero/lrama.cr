# CLI define values and input lifecycle evidence

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). This archive completes the CLI
lifecycle phase and retains the earlier intermediate checkpoint in
[cli-lifecycle-checkpoint](../cli-lifecycle-checkpoint/README.md).

## Recorded Red and Green

The checkpoint Red fixtures preserve bare `-D` nil versus explicit empty, literal
comma/equal/Unicode values, the empty-argument nil key, canonical option/grammar
Hash identity and retained input on parser reuse. Source probes and matching
focused Green are archived there.

Additional source-derived characterization found four native mismatches in the
checkpoint implementation: header derivation kept the last extension
(`./parse.c.h` instead of `./parse.h`), `--header=` and `--diagram=` lost explicit
empty values to omitted/default handling, and a reused parser's bare `-H` failed
to reset the previous header filename. [Red output](red-header-options.txt)
records those four failures against the previous implementation. Native now
shares the source last-extension rule and explicit-empty optional behavior;
[`spec/cli_lifecycle_spec.cr`](../../../spec/cli_lifecycle_spec.cr) and
[`spec/option_parser_spec.cr`](../../../spec/option_parser_spec.cr) pass 17 focused
examples. Nearest upstream `option_parser_spec.rb` + `command_spec.rb` pass 55
examples; the full upstream suite passes 803 examples with isolated global/system
git config (the host commit-msg hook otherwise rejects a differential fixture's
short commit message) ([log summary](gates.json)).

## Shared observation scope

`make spec-cli-lifecycle` compares:

- **43 complete shared records** per frontend: 25 fresh option parses, eight
  parser-reuse lifecycle scenarios and ten grammar-identity/`ielr_defined?` cases.
  Snapshots preserve full option data, ordered define `to_a` pairs (including nil
  keys/values), report/trace/profile order, derived report/header paths, mutated
  argv, object/hash identity, file/STDIN read-close state and retained streams.
- **13 source/native option boundaries** per backend: source/native defaults,
  missing/invalid call error classes/messages/argv, default abort behavior,
  native `--cst`, and empty-CSV entry handling.
- **17 actual CLI workflows** per frontend: complete stdout/stderr, status, output
  replacement, default/explicit report state IDs and IELR markers, and full
  language-specific generated table/location/recovery projections. File and
  named-STDIN cases include the literal `lr.type=ielr,custom=value` LALR result,
  duplicate/empty/bare overrides and directive precedence.
- **10 CLI boundary records** per backend: version, help, missing grammar/STDIN
  name, invalid option, missing define argument, header output, debug trace,
  custom skeleton and native `--cst`. Large/nondeterministic debug and path-bearing
  skeleton errors use explicit stable classifications rather than filtered parity.
- **Execution:** four define modes (`default`, `lalr`, `ielr` and the literal
  comma value) compile/execute one source C parser and sixteen native parsers
  across both grammar frontends and both generated lexer backends. The classic
  `acd/bce/ace/bcd/acc` split proves IELR accepts all four valid inputs while
  LALR and the literal comma value reject `ace`/`bcd`. In-process probes confirm
  named-STDIN CLI runs leave `STDIN` open.

Fixtures and collectors live under `spec/fixtures/cli_lifecycle/`,
`scripts/audit/cli_lifecycle_*` and `spec/integration/cli_lifecycle.sh`; the
runner script is `make spec-cli-lifecycle`. Scratch data stays in
`temp/cli-lifecycle/`.

## Ledger and verification

[Verification](verify.json) and [check](check.json) cover the primary
`OptionParser#parse` policy; additional fresh eligible receipts/checks are
archived for
[`parse_by_option_parser`](verify-parse-by.json) ([check](check-parse-by.json)),
[`Options#initialize`](verify-options.json) ([check](check-options.json)) and
[`Grammar#ielr_defined?`](verify-grammar.json) ([check](check-grammar.json)).
Each verifies 43 observations per source/native/Logos check (129 executed
observations per row). Partial-row receipts are refreshed at revision 231;
`Grammar#ielr_defined?` was verified/checked at revision 230 before
[completion preview](complete-preview.json) and
[completion](complete.json) promoted only it to `ported` at revision 231.
Nine reviewed OptionParser/Options/Grammar rows are `partial` with current
references; canonical revision advances 221 to 231 (234 ported / 328 partial /
13 divergence / 1,407 missing). [Effective configuration](effective-config.json)
and [typed reconciliation](reconciliation.json) are archived alongside
[gate hashes](gates.json).

## Native boundaries and next phases

Explicit boundaries kept out of parity claims: native error class/message and
CLI help/version/error output wording, C debug trace and header/custom-skeleton
output, optional profile-gem execution, native `--cst` extension, native option
default skeleton/outfile (`crystal/parser.ecr`, `y.tab.cr`) and empty-CSV entry
filtering. Option parsing, define/argument identity, input ownership, report
paths and LALR/IELR execution match source in the scoped corpus.

Next queued phases are [CLI command/reporter/tracer contracts](../../parity/cli-report-api-contracts.md)
and [full acceptance and ledger closeout](../../parity/full-acceptance-closeout.md).
The resolver re-audit remains deferred at the user's request.
