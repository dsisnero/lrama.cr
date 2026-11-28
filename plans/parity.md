# Parity plan — lrama.cr

## Where we are

- **Current focus:** precedence usage parity is complete; metadata writers and
  optional constructor behavior are next.
- **Next up:**
  1. Characterize and match precedence metadata writers/optional constructors;
     see [subsequent feature scope](parity/precedence.md#subsequent-features).
  2. Resolve Counter's Int32 overflow and supported integer-domain gap.
  3. Audit remaining grammar frontend behavior, then state analysis, runtime/codegen,
     and CLI/reporting.
  4. Repair native Ruby discovery/reconciliation coverage before a parser migration.
- **Status by area:**
  - Tooling: resume checklist and inventory gates installed; Ameba 1.7.0 is
    built locally by `make lint`, with all findings resolved. Alys is pinned to
    the tested macOS compatibility fork (`f614736`); normal installation and
    real allocation tracing work. The [patch record](../docs/patches/alys-macos.md)
    also records sampled regex-automata DFA-construction allocation candidates;
    no regex-automata implementation changes were made.
  - Grammar frontend: Type, Reference, and parameterized action binding have nine
    ported rows. Named-reference numbering is partial with regression coverage.
    Precedence usage now matches lazy readers and direct collection mutation.
    Metadata/constructor contracts and counter overflow remain confirmed gaps.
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
  - Ledger: 14 `ported`, 20 `partial`, six `intentional_divergence`, and 1,019
    `missing` declaration rows. The generated test snapshot retains 201 baseline
    rows; four bitmap cases have Crystal equivalents, and Type has eight
    characterization specs. Counts are not completion percentages. Earlier
    evidence: [initial audit](parity/initial-audit.md).
  - Native candidate audit drops 109 Ruby `interface` declarations; cached
    Chiasmus v0.3.4 reconciliation emits no Ruby definitions despite scanning
    133 files. Its empty mapping output is unusable; retain the regex ledger.
  - Preserve the generated regex vocabulary; review any parser or scope migration.
- **Last implementation checkpoint:** `650ed4e` (precedence usage tracking),
  pushed to `origin/main`; Reference checkpoint `48630e1` remains complete.
- **Gates (2026-11-28):** `make lint` (137 files, zero findings), `make test`
  (129 examples), and `make inventory` pass (1,059 declarations, 201 tests;
  regex backend). No-codegen library compilation and audit-probe lint pass.
  Focused precedence/reporter/IELR/warnings/golden checks pass 16 examples.
  Paired probes agree on usage and Reference behavior; only metadata setters
  and Counter bounds differ. `make spec-logos` passes (129 frontend specs and
  generated lexer contracts). Earlier `make build` passed. Alys installation
  and `make spec-alys` pass with the pinned compatibility fork on macOS arm64.
  The fork's unit and recorder/converter integration checks also pass.
  With mise Ruby 4.0.10, upstream RSpec passes 344 examples and the adversarial
  wrapper exits successfully (completion caveat below).
- **Separate parity-signoff limitations:** native vocabulary audit previously
  dropped 109 interface declarations; cached structural reconciliation emitted
  zero Ruby definitions. Ruby dependencies are installed under mise Ruby, and
  upstream `bundle exec rspec` now passes 344 examples. The adversarial wrapper
  still emits `complete_count=0` and `incomplete_count=0`; its completion result
  remains unusable as parity evidence. Retain the regex ledger.

## Phase 1 — Restore gates and audit the existing port

- [x] Resolve the pinned Ameba/compiler mismatch without weakening lint policy.
- [x] Fix existing lint findings and establish passing build/spec gates.
- [x] Restore bitmap conversion/ordering parity with upstream characterization.
- [x] Implement Grammar::Type value equality with regression specs.
- [x] Audit precedence, reference, and counter declaration contracts.
- [x] Restore shared mutable references in action binding and rule construction.
- [x] Match precedence usage collections and predicates ([feature plan](parity/precedence.md)).
- [ ] Match precedence metadata writers and constructor contracts.
- [ ] Resolve counter overflow and integer-domain differences.
- [ ] Map remaining grammar frontend behavior to upstream tests and ledger evidence.
- [ ] Map state construction/conflict analysis behavior and evidence.
- [ ] Map runtime/code generation and characterize Crystal-specific behavior.
- [ ] Map CLI/reporters/diagnostics and identify concrete remaining gaps.

The [original roadmap](../plan.md) retains detailed feature descriptions and
source-module references. It is background, not a second current-status ledger.
Break audited gaps into feature-sized next steps here; do not infer completion
from the roadmap or matching filenames.

## Linked plans and evidence

- **Active next feature:** precedence metadata/constructor parity
  ([scope](parity/precedence.md#subsequent-features)).
- **Complete:** [precedence usage parity](parity/precedence.md).
- **Next area:** counter bounds, then the remaining grammar frontend audit.
- [Declaration contract audit](parity/declaration-contracts.md) records confirmed
  differences and the completed Reference follow-up.
- [Initial audit](parity/initial-audit.md) records the earlier inventory review.
- [Completed checkpoints](parity/completed.md) retains Logos, tooling, bitmap,
  Type, and Reference implementation history. Open only when needed.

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
