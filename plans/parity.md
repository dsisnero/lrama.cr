# Parity plan — lrama.cr

## Where we are

- **Current focus:** bitmap conversion/ordering behavior restored with the
  documented native representation; Grammar::Type value equality is next.
- **Next up:**
  1. Add `Grammar::Type` equality specs and implement upstream value equality.
  2. Audit the remaining grammar frontend, then state analysis, runtime/codegen,
     and CLI/reporting; map existing behavior before planning implementations.
  3. Repair native Ruby discovery/reconciliation coverage before a parser migration.
- **Status by area:**
  - Tooling: resume checklist and inventory gates installed; Ameba 1.7.0 is
    built locally by `make lint`, with all findings resolved.
  - Grammar frontend: counter, precedence, reference, and type fragments audited
    as partial; confirmed Type equality gap. Remaining frontend unaudited.
  - State analysis: bitmap conversion cases and ordering fixed; its six rows
    document the intentional Set representation. Digraph remains partial;
    LALR/IELR and counterexample behavior remain unaudited.
  - Runtime/codegen: Logos-generated lexers now explicitly preserve rule order
    and reject unsupported states; broader runtime/codegen parity unaudited.
  - CLI/reporters: option and reporter specs exist; parity unaudited.
- **Scoping notes / gotchas:**
  - Primary pin: `ruby/lrama v0.7.1-11-gb5eba1e`
    (`b5eba1e35c19ad0911b486fe31acf16f4217b7da`) under `lrama/`.
  - Regex discovery covers the complete reference checkout, including Ruby code
    in docs/examples. It does not capture every grammar/template behavior.
  - Ledger: 32 `partial`, six `intentional_divergence`, and 1,021 unaudited
    `missing` declaration rows. The generated test snapshot retains 201 baseline
    rows; four bitmap cases now have Crystal equivalents. Counts are not completion
    percentages. Earlier evidence: [initial audit](parity/initial-audit.md).
  - Native candidate audit drops 109 Ruby `interface` declarations; cached
    Chiasmus v0.3.4 reconciliation emits no Ruby definitions despite scanning
    133 files. Its empty mapping output is unusable; retain the regex ledger.
  - Preserve the generated regex vocabulary; review any parser or scope migration.
- **Last completed commit:** this plan refresh accompanies bitmap parity;
  the prior checkpoint is `f9bdd38` (quality-gate restoration).
- **Gates (2026-11-27):** `make install`, `make lint` (134 files, zero findings),
  `make test` (98 examples), and `make build` pass on Crystal 1.22.3.
  `make inventory` passes (1,059 declarations, 201 tests; regex backend).
  Eight bitmap specs pass; all five original Ruby bitmap/reporter examples pass
  independently. `make spec-logos` passes (98 frontend specs and generated lexer
  contracts). The combined report matches the pinned Ruby output byte for byte.
- **Separate parity-signoff limitations:** native vocabulary audit previously
  dropped 109 interface declarations; cached structural reconciliation emitted
  zero Ruby definitions. Upstream adversarial signoff remains unverified due to
  missing Ruby dependencies and zero-item completion output. These are not
  evidence of full behavioral parity; retain the regex ledger.

## Phase 1 — Restore gates and audit the existing port

- [x] Resolve the pinned Ameba/compiler mismatch without weakening lint policy.
- [x] Fix existing lint findings and establish passing build/spec gates.
- [x] Restore bitmap conversion/ordering parity with upstream characterization.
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
- Current validation from the Logos commit: both frontend suites pass (83 examples);
  generated-lexer contract checks pass for both backends, including state rejection.
  The subsequent tooling update resolves the former lint/toolchain failures.

## Quality tooling update

- Ameba is locked to 1.7.0 and constrained to `~> 1.7.0`; `make lint` builds
  `bin/ameba` from that dependency instead of using a global installation.
- The declared Crystal minimum is 1.19.1, matching the existing Logos dependency.
- Recovery tests characterize error shifts, panic-stack popping, synchronization,
  follow-token fallback, direct/default-reduction repair simulation, and bounded
  repair search. Table lookup is shared without changing those contracts.
- Removed redundant returns/assignments and fixed style findings. Existing metric
  exemptions remain unchanged; no new exclusions or raised thresholds were added.
- This tooling/refactor task leaves curated ledger statuses unchanged. It does
  not close an upstream behavioral parity feature.

## Bitmap conversion update

- All four upstream bitmap examples have Crystal equivalents in
  `spec/bitmap_spec.cr`. Eight specs cover those cases plus negatives, duplicate
  and high positions, set algebra, array bounds, and mutation isolation.
- Constructors ignore negative bit positions, matching Ruby singleton shifts;
  `to_array` sorts a fresh array without mutating the stored set.
- The combined reporter golden changes one lookahead order. The updated entire
  report matches the pinned Ruby implementation byte for byte for the same grammar
  and reporting options; the previous golden preserved insertion order.
- The six bitmap declaration rows are `intentional_divergence`: Set(Int32)
  replaces raw integer bitsets, with an Int32 position domain. No claim of
  interchangeable Ruby/Crystal signatures is made. See
  [bitmap representation](../docs/migration.md#bitmap-representation).
- Generated source/test snapshots remain unchanged.

Run the original Ruby tests without the unrelated Bundler development dependencies
from the repo root:

```bash
ruby -I lrama/lib -r lrama/bitmap -r rspec/autorun \
  -e 'load "lrama/spec/lrama/bitmap_spec.rb"'
```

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

- Bitmap storage intentionally uses `Set(Int32)` rather than Ruby Integer;
  constructors and conversion behavior are characterized over native bitmaps.
  Raw integer bitmap arguments and arbitrary-size position values are not exposed.
