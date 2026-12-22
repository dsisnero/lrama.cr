# CLI define values and input lifecycle — complete

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Completed 2026-12-22.
The earlier intermediate checkpoint remains archived in
[cli-lifecycle-checkpoint](../receipts/cli-lifecycle-checkpoint/README.md).

## Capability

`Options#define` and `Grammar#define` share one nullable `Hash(String?, String?)`
through option parsing and grammar parsing. Each `-D`/`--define` argument splits
once at the first equals sign: bare values stay nil, explicit trailing equals is
an empty string, literal commas and further equals signs remain in keys/values,
and empty `--define=` is `[nil,nil]` while `--define==value` uses an empty key.
Insertion order, repeated-key overrides and option/define identity survive parser
reuse. `%define` directives mutate the same canonical hash as the supplied
options; later caller edits are visible to both.

Fresh option parsing starts with `STDIN`; named-STDIN mode updates `grammar_file`
but does not reset a reused parser's retained input reference. File inputs are
opened on parse and owned by the caller until read/close; CLI reads and closes
file inputs while leaving `STDIN` open. Reuse retains options, report accumulation,
trace/profile replacement, derived report/header files and the source's unusual
`-H` versus `-d` header-file behavior. Explicit `--header=` and `--diagram=`
distinguish empty values from omitted optional arguments; derived paths use the
source last-extension rule. Actual CLI execution treats
`--define=lr.type=ielr,custom=value` as one literal value and therefore stays
LALR, matching the source.

## Shared acceptance

`make spec-cli-lifecycle` passes:

- **43 complete shared option/lifecycle records** per frontend include full option
  snapshots, ordered define pairs, report/trace/profile selections, derived
  paths, open/read/close stream observations, parser reuse identity/retention and
  caller-supplied grammar define edits. Thirteen source/native boundary records
  preserve defaults, error classes/messages, argv behavior, `STDIN` and native
  `--cst` extension differences, plus empty CSV entry handling.
- **17 CLI workflows** compare status, complete stdout/stderr, output replacement,
  report creation/state IDs/IELR markers and full language-specific generated
  table/location/recovery projections across file and named-STDIN inputs. Ten
  CLI boundary records cover version/help/error/debug/header/skeleton/`--cst`.
- **Four define modes** execute in source C and sixteen native parsers across both
  grammar frontends and generated lexer backends. `ielr` accepts all four classic
  splitting inputs; `lalr`, duplicate overrides and the literal comma value reject
  them. In-process probes confirm named-STDIN CLI execution leaves `STDIN` open.
- Nearest upstream option/command RSpec passes 55 examples.

## Ledger and boundaries

Nine reviewed OptionParser/Options/Grammar rows move to `partial` with current
notes/references at revision 230; `Grammar#ielr_defined?` is completed through
verified evidence to `ported` at revision 231. Canonical ledger: 234 `ported`,
328 `partial`, 13 `intentional_divergence`, 1,407 `missing`. Fresh source/native/
Logos verification, check and completion previews are archived with the effective
configuration in [the CLI lifecycle receipts](../receipts/cli-lifecycle/README.md).

Native error classes/messages, help/version/error output, debug trace, C header/
custom skeleton output, profile gems and the native `--cst` extension remain
explicit boundaries rather than hidden parity claims. Broader Command/Logger/
Reporter/Tracer APIs, Context table queries, Output template helpers and the final
clean-install/full-source-suite closeout are queued in
[CLI command/reporter/tracer contracts](cli-report-api-contracts.md) and
[full acceptance](full-acceptance-closeout.md). The resolver re-audit remains
deferred at the user's request.
