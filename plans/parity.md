# Parity plan — lrama.cr

## Where we are

- **Current focus:** Logos shard and both lexer integrations validated; return
  next to the existing lint/toolchain and behavioral parity gaps.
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
  - Runtime/codegen: Logos-generated lexers now explicitly preserve rule order
    and reject unsupported states; broader runtime/codegen parity unaudited.
  - CLI/reporters: option and reporter specs exist; parity unaudited.
- **Scoping notes / gotchas:**
  - Primary pin: `ruby/lrama v0.7.1-11-gb5eba1e`
    (`b5eba1e35c19ad0911b486fe31acf16f4217b7da`) under `lrama/`.
  - Regex discovery covers the complete reference checkout, including Ruby code
    in docs/examples. It does not capture every grammar/template behavior.
  - Ledger: 38 `partial` rows across seven inspected source files, 1,021 unaudited
    `missing` rows. All 201 generated test rows remain unaudited. These are not
    completion percentages. Evidence: [initial audit](parity/initial-audit.md).
  - Native candidate audit drops 109 Ruby `interface` declarations; cached
    Chiasmus v0.3.4 reconciliation emits no Ruby definitions despite scanning
    133 files. Its empty mapping output is unusable; retain the regex ledger.
  - Preserve the generated regex vocabulary; review any parser or scope migration.
- **Last completed commit:** `3eded9c` (initial parity audit). The Logos
  integration update and its regression results accompany this plan refresh.
- **Gates (2026-11-27):** formatting passes; `ameba src spec` reports 14 existing
  findings in counterexamples, diagram, grammar parser, user code, and runtime
  parser. `make inventory` passes (1,059 declarations, 201 tests; backend regex).
  `make install` installs dependencies but its pinned Ameba 1.6.4 postinstall
  fails on Crystal 1.22.3: `Crystal::Lexer#next_string_array_token` is unavailable.
  `make test` passes (83 examples). `make build` now passes after updating the
  Logos dependency graph; the earlier `FETCH_HEAD` failure is resolved. Native
  vocabulary audit fails (109 dropped interface declarations); structural
  reconciliation is unusable (zero Ruby definitions).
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

## Logos integration update

- Logos updated from `39abc72` to `705b2d2` with regex-automata 0.2.1 and
  regex-syntax 0.5.0; unrelated locked shards remain unchanged.
- Grammar frontend reuses a cursor over the full input, synchronizes scanner byte
  positions, and avoids copying the remaining input for every token/lookahead.
- Generated lexer rules receive descending explicit priorities to preserve
  Lrama's earlier-rule tie-breaking, including skips. Table constants are excluded
  from the Logos compilation branch. Unsupported lexer states fail at compile time.
- `make spec-logos` covers both integrations using normal shard resolution.
- Six upstream lexer method rows are conservatively marked partial with code/spec
  evidence. Existing Crystal character-based columns remain a documented difference
  from upstream Ruby byte columns for Unicode; no full lexer parity is claimed.
- Current validation: default and Logos frontend suites pass (83 examples each);
  generated-lexer contract checks pass for both backends, including state rejection.
  Existing lint/toolchain failures above remain; no performance claim is made.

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
