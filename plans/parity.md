# Parity plan — lrama.cr

## Where we are

- **Current focus:** establish resumable scaffolding and an honest, pinned
  inventory baseline; behavior mapping has not been audited.
- **Next up:**
  1. Restore a clean local toolchain baseline: resolve pinned Ameba compatibility
     and the existing lint findings, then rerun all gates.
  2. Audit grammar frontend parity against upstream tests; map existing Crystal
     implementations to inventory rows before scheduling missing behavior.
  3. Audit state analysis, runtime/codegen, and CLI/reporting in that order.
- **Status by area:**
  - Scaffolding: resume checklist, entrypoint, canonical inventory gates installed.
  - Grammar frontend: Crystal code/specs exist; symbol parity unaudited.
  - State analysis: LALR/IELR and counterexample specs exist; parity unaudited.
  - Runtime/codegen: implementation and specs exist; parity unaudited.
  - CLI/reporters: option and reporter specs exist; parity unaudited.
- **Scoping notes / gotchas:**
  - Primary pin: `ruby/lrama v0.7.1-11-gb5eba1e`
    (`b5eba1e35c19ad0911b486fe31acf16f4217b7da`) under `lrama/`.
  - Regex discovery covers the complete reference checkout, including Ruby code
    in docs/examples. It does not capture every grammar/template behavior.
  - All 1,059 declaration and 201 test rows begin `missing`: this means
    unaudited, not an assertion that the existing Crystal implementation is absent.
    Do not use these counts as a completion percentage.
  - Preserve the generated regex vocabulary; review any parser or scope migration.
- **Last commit before scaffolding:** `4a016a8`
  (`chore(release): bump version to 0.2.0`).
- **Gates (2026-11-27):** formatting passes; `ameba src spec` reports 14 existing
  findings in counterexamples, diagram, grammar parser, user code, and runtime
  parser. `make inventory` passes (1,059 declarations, 201 tests; backend regex).
  `make install` installs dependencies but its pinned Ameba 1.6.4 postinstall
  fails on Crystal 1.22.3: `Crystal::Lexer#next_string_array_token` is unavailable.
  `make test` passes (81 examples). `make build` is blocked by a shard cache
  fetch permission error (`FETCH_HEAD`); direct CLI compilation is checked
  separately and passes.

## Phase 1 — Restore gates and audit the existing port

- [ ] Resolve the pinned Ameba/compiler mismatch without weakening lint policy.
- [ ] Fix existing lint findings and establish passing build/spec gates.
- [ ] Map grammar frontend behavior to upstream tests and ledger evidence.
- [ ] Map state construction/conflict analysis behavior and evidence.
- [ ] Map runtime/code generation and characterize Crystal-specific behavior.
- [ ] Map CLI/reporters/diagnostics and identify concrete remaining gaps.

The [original roadmap](../plan.md) retains detailed feature descriptions and
source-module references. It is background, not a second current-status ledger.
Break audited gaps into feature-sized next steps here; do not infer completion
from the roadmap or matching filenames.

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
