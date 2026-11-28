# Parity plan — lrama.cr

## Where we are

- **Current focus:** initial parity audit recorded; restore clean gates and
  close confirmed behavioral gaps before claiming completed port features.
- **Next up:**
  1. Resolve pinned Ameba/compiler compatibility and existing lint findings.
  2. Add upstream bitmap characterization specs and restore ascending output
     order without losing the Crystal representation's semantics.
  3. Add `Grammar::Type` equality specs and implement upstream value equality.
  4. Audit the remaining grammar frontend, then state analysis, runtime/codegen,
     and CLI/reporting; map existing behavior before planning implementations.
  5. Repair native Ruby discovery/reconciliation coverage before a parser migration.
- **Status by area:**
  - Scaffolding: resume checklist, entrypoint, canonical inventory gates installed.
  - Grammar frontend: counter, precedence, reference, and type fragments audited
    as partial; confirmed Type equality gap. Remaining frontend unaudited.
  - State analysis: bitmap/digraph fragments audited as partial; confirmed bitmap
    ordering gap. LALR/IELR and counterexample behavior remain unaudited.
  - Runtime/codegen: implementation and specs exist; parity unaudited.
  - CLI/reporters: option and reporter specs exist; parity unaudited.
- **Scoping notes / gotchas:**
  - Primary pin: `ruby/lrama v0.7.1-11-gb5eba1e`
    (`b5eba1e35c19ad0911b486fe31acf16f4217b7da`) under `lrama/`.
  - Regex discovery covers the complete reference checkout, including Ruby code
    in docs/examples. It does not capture every grammar/template behavior.
  - Ledger: 32 `partial` rows across six audited source files, 1,027 unaudited
    `missing` rows. All 201 generated test rows remain unaudited. These are not
    completion percentages. Evidence: [initial audit](parity/initial-audit.md).
  - Native candidate audit drops 109 Ruby `interface` declarations; cached
    Chiasmus v0.3.4 reconciliation emits no Ruby definitions despite scanning
    133 files. Its empty mapping output is unusable; retain the regex ledger.
  - Preserve the generated regex vocabulary; review any parser or scope migration.
- **Last completed commit:** `93bcee7` (resumable scaffolding). The initial
  audit and its ledger decisions are recorded with this plan update.
- **Gates (2026-11-27):** formatting passes; `ameba src spec` reports 14 existing
  findings in counterexamples, diagram, grammar parser, user code, and runtime
  parser. `make inventory` passes (1,059 declarations, 201 tests; backend regex).
  `make install` installs dependencies but its pinned Ameba 1.6.4 postinstall
  fails on Crystal 1.22.3: `Crystal::Lexer#next_string_array_token` is unavailable.
  `make test` passes (81 examples). `make build` is blocked by a shard cache
  fetch permission error (`FETCH_HEAD`); direct CLI compilation is checked
  separately and passes. Native vocabulary audit fails (109 dropped interface
  declarations); structural reconciliation is unusable (zero Ruby definitions).
  Adversarial signoff fails: upstream Bundler lacks `memory_profiler`; dependency
  resolution cannot reach rubygems.org. Its completion stage reports zero analyzed
  items and is rejected as evidence. Strict file-reference gates pass, and a
  deliberate stale-reference probe is correctly rejected.

## Phase 1 — Restore gates and audit the existing port

- [ ] Resolve the pinned Ameba/compiler mismatch without weakening lint policy.
- [ ] Fix existing lint findings and establish passing build/spec gates.
- [ ] Restore bitmap conversion/ordering parity with upstream characterization.
- [ ] Implement Grammar::Type value equality with regression specs.
- [ ] Map remaining grammar frontend behavior to upstream tests and ledger evidence.
- [ ] Map state construction/conflict analysis behavior and evidence.
- [ ] Map runtime/code generation and characterize Crystal-specific behavior.
- [ ] Map CLI/reporters/diagnostics and identify concrete remaining gaps.

The [original roadmap](../plan.md) retains detailed feature descriptions and
source-module references. It is background, not a second current-status ledger.
Break audited gaps into feature-sized next steps here; do not infer completion
from the roadmap or matching filenames.

## Audit evidence

[Initial audit](parity/initial-audit.md) records six inspected modules,
reproducible paired Ruby/Crystal probes, confirmed differences, and rejected
native reconciliation output. The audit is tracking work, not a completed
behavioral feature; no feature is marked complete while gates fail.
The [entrypoint](../AGENTS.md) defines repository gates and feature completion.

## Inventory policy

[The curated port inventory](inventory/ruby_port_inventory.tsv) owns symbol
status and evidence. Source/test manifests are pinned discovery snapshots; they
remain unaudited reference lists. Keep `# baseline=` and `# kinds=` comments when
editing. `make inventory` checks all three manifests and their reference paths
using the installed canonical skill. Its success proves structural consistency,
not behavioral equivalence. Never regenerate the curated ledger over manual work.

## Intentional divergences

- Crystal parser output and `Lrama::Runtime` replace upstream C-oriented output.
  This is the port's target; behavior differences still require characterization
  tests and explicit evidence before marking individual symbols complete.
