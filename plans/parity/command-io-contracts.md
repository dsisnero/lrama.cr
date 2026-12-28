# Command failure/input ownership and output preservation

Integration status: the three reviewed Command repairs passed
[clean acceptance](../receipts/command-stack-integration/README.md); publication
to main awaits explicit approval after automatic review blocked the default push.
Earlier branch/unmerged and next-handoff notes below describe their original
checkpoints; current ordering is canonical in ../parity.md.

## Scope and source contract

Review on main checkpoint `c4155c4`, isolated from the generator feature branch,
its preserved shared ledger and original stash. Selected candidate probes were
reused from that stash and independently executed; unrelated iCalendar and
token-name changes were not restored. This is scoped evidence, not whole-port
completion. The queued repair stops at its reviewable handoff.

Pinned `lrama/lib/lrama/command.rb` reads input, then closes it unless it is
STDIN. A read failure leaves input open; a close failure stops before grammar
construction. Parse failure happens after successful file closure. Rendering
buffers output before File.write. Source Command specs cover named STDIN,
file generation and existing output preservation after a partial render failure.
No ensure-close behavior is required. Native Command follows this ownership order.

Ruby abort/SystemExit and IO/Errno exceptions differ from native typed exceptions;
custom C skeletons are unsupported by the Crystal generator. Exact source/native
error records remain separate; status, workflow order, input state and output bytes
are compared at the supported boundary. Preservation does not promise atomic writes
if File.write itself fails, nor preservation of independently generated reports.

## Red / Green

Fresh baseline: preflight, lint (223 files), 1,620 specs and real SQLite inventory
(1,982 rows, 17 known provider warnings) pass in the isolated checkout. Root feature
baseline passes lint and 1,895 specs; root inventory retains its known missing refs.

The eleven paired IO observations agree. A supported filename mismatch is observed:
source accepts digit-leading output names and its generated C executes, while native
Command returns success with illegal `class 42Parser` / `class 007` declarations.
Fresh Red from the root checkout:
`crystal spec temp/command-io-review/spec/command_contracts_spec.cr`: five examples, two failures;
actual CLI generation followed by `crystal build temp/42-parser.cr` fails with
`expecting token CONST, not 42`. Raw logs and hashes are archived with the receipt.

Green prefixes `Parser` only when the derived class name begins with a digit.
Empty/punctuation-only names retain the existing Parser fallback; ordinary names
retain their existing derivation. Nine maintained specs cover workflow, IO failure
ownership, parse/render output preservation, named STDIN and both repaired names.
The STDIN specs use an independent saved descriptor and restore it in ensure;
Object#dup shares the descriptor and cannot safely save process STDIN.

`make spec-command-io` compares eleven complete IO observations plus nine explicit
exception boundaries in each frontend. It records four actual CLI failures per
implementation (parse/render, file/named STDIN), preserving complete stderr/status
and old output bytes. Source render backtrace paths normalize only the checkout root.
It compiles/executes two source C and twelve native generated consumers: ordinary,
42-parser and 007 paths, both grammar frontends and both generated lexer backends.
These generated runs are separate from the direct receipt's observation counts.

## Acceptance and parity

Acceptance passes: lint 223 files; default/Logos 1,626 specs each; Command IO,
CLI lifecycle/report, unchanged upstream Command specs, preflight and real SQLite
inventory (1,982 rows, 17 known provider warnings). Fresh Porting verification
executes all 33 observations without skips; its eligibility result is true.
[Receipts and gate hashes](../receipts/command-io/README.md) retain exact boundaries
and the partial reconciliation limitation (853 missing signatures).

Three Command rows retain partial
status for broader source/native API domains; only scoped evidence/references are
refreshed through real Porting. Do not apply complete for whole-method claims.

## Concrete queued handoff — do not start automatically

Completed in the stacked class-name review; [current evidence and next handoff](command-class-names.md).

Original next candidate: generated class names colliding with Crystal core constants.
First probe `-o int32.cr` against source `int32.c`, then compile both outputs.
Only after observing a supported mismatch add its Red test and choose a narrow
fallback. Source evidence is Command render_output / filename handling; native
parser_class_name and Generator::Crystal consume the name. Acceptance must preserve
ordinary/numeric naming, typed value channels, generated lexers and user prologue
visibility across both frontends, plus lint/spec/inventory and generated execution.
No collision repair, residual-claim sweep or deferred resolver re-audit is included here.
