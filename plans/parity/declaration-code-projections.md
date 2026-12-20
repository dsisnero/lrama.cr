# Declaration code records and consumers (queued)

Next after the completed [lexer-token phase](lexer-tokens.md). This is a queued
scope, not completed parity evidence. Use the required Red → Green → code gates →
parity/next steps → commit/sync loop from [AGENTS.md](../../AGENTS.md#required-feature-loop).

## First actionable task and expected Red

Read the pinned `lrama/lib/lrama/grammar/{printer,destructor,error_token}.rb`
and corresponding native files, plus the printer/destructor code wrappers and
nearest upstream specs. Printer is a mutable Ruby Struct; native Printer currently
exposes getters only. Add a source-backed regression for changing each field on a
fully initialized Printer, preserving selector/code identity and the new line
number. Run it against current native code and record the missing-setter failure
before implementing the supported typed contract. Required/non-nil native field
and integer domains must remain explicit; do not infer whole-Struct parity.

## Coherent phase scope

- Characterize public construction/read/write contracts and identity for Printer,
  Destructor and ErrorToken; respect the source's different mutability contracts.
- Compare complete selector/token/span/line snapshots from real declarations,
  before and after prepare, and direct translated-code successes/failures. Cover
  typed references, protected literal/comment text and native syntax boundaries.
- Integrate any supported API changes with grammar evaluation, the existing symbol
  bindings and generator consumers. Preserve previous resolver selection evidence;
  this phase does not reopen lookup priority or the deferred resolver re-audit.

## Observable exit checks and handoff

The intended Red passes after implementation; paired observations agree in both
frontends within explicit native domains; affected generated consumers execute.
Run `make lint`, `make test`, `make inventory`, relevant declaration/reference and
runtime integrations, and the Logos frontend/generated-lexer checks. Record actual
commands, results and remaining boundaries rather than assuming earlier evidence
certifies changed paths. New completion claims require exact policies and receipts;
keep wider classes partial where source Struct/API domains remain unsupported.

Update the canonical ledger/export, this phase's evidence, and the main plan's
`Where we are` and ordered `Next up`. Choose the next coherent phase from remaining
reviewed gaps, naming its first regression and integration acceptance checks.
Review and commit the entire phase, pull/rebase, push and confirm clean sync.
