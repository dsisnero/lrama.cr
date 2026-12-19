# Linked grammar diagrams — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Capability and scope

Replace the native text-only `--diagram` output with accessible, linked SVG
railroad diagrams. Preserve first-LHS order, alternatives, terminal/nonterminal
labels, stable unique section anchors, forward links and reverse references.
Hide synthetic midrule productions and their RHS symbols while retaining genuine
empty rules. Render without mutating prepared grammar or requiring JavaScript.

The worklist exposes the missing `Diagram#linked_sections` API. Existing native
`diagram.cr` already owns rendering and CLI integration; extend that model rather
than adding a second renderer. Ruby uses railroad_diagrams 1.1.0; native SVG
geometry/style is an explicit representation boundary, not byte-level SVG parity.
C output and Ruby ERB template/plugin loading remain outside the native target.

## Shared acceptance

- Source-derived native cases cover grouping, empty/recursive/duplicate edges,
  action-only/midrule productions, undefined references, collisions and escaping.
- Paired observations compare section identities/order, full label/link streams,
  reverse references and grammar invariance in both grammar frontends.
- Real CLI output has valid internal links and SVG, correct output paths, no text
  fallback or scripts, and successful parser generation/execution.
- Record scoped native boundaries and real verification evidence through Porting;
  update canonical references/decisions without changing original TSVs.
- Lint, tests, inventory, build, Logos and Alys pass; commit and sync as one phase.

## Implementation and boundaries

`Diagram#linked_sections` returns native named tuples with `name`, `id`, `svg`
and `referenced_by`. Sections group prepared rules by first LHS occurrence.
Both sections and symbols whose rules have `original_rule` are omitted. Reverse
references deduplicate edges in first-source order; terminals never create edges,
and undefined nonterminals remain visible without links. Each alternative has an
SVG rail, including genuine empty/action-only alternatives. XML::Builder escapes
all SVG text/attributes; HTML names and reverse-reference labels are escaped.
Accessible SVG titles and `role="img"` describe each rule. Rendering is repeatable
and leaves rule arrays, symbols, original-rule pointers and displays unchanged.

Native SVG layout and CSS intentionally differ from railroad_diagrams. The
native four-field section record does not expose Ruby's Unicode `text` diagram;
Ruby ERB templates, gem loading and method keyword spellings are outside this
native API. Existing `template_name` compatibility arguments remain ignored.
The Diagram class and its three audited entrypoints remain **partial**; no whole
Ruby API or exact-SVG completion is claimed.

Native anchors also stay globally unique for suffix-shaped collisions. For names
`a`, `a!`, `a-2`, railroad_diagrams 1.1.0 returns duplicate `rule-a-2` anchors;
native output uses `rule-a`, `rule-a-2`, `rule-a-2-2`. This deliberate improvement
prevents incorrect link targets. Ordinary collision and Unicode slug observations
match the source; the additional suffix case has its own native spec.

## Evidence and reproduction

`make spec-linked-diagrams` compares eight complete scoped observations per
frontend (23 sections per run): ordered names/IDs, every SVG label and forward
link, all reverse references, complete HTML link integrity, absence of text/script
fallback, repeat rendering and rule displays, RHS symbol identities and original-rule pointer invariance. Fixtures cover
alternatives, recursion, aliases/characters, typed/untyped midrules, genuine empty
rules, unresolved references, escaped labels, Unicode collisions and no rules.
The comparison excludes geometry/style by the declared native representation
boundary; it does not normalize mismatching observations.

The real CLI is built with both grammar frontends. Explicit/default diagram
paths are checked using HTML parsing and full SVG XML parsing. Generated parsers
execute nonempty/empty inputs in both generated lexer modes: eight successful
parses across both grammar frontends. Five additional native examples assert the
source-derived behavior, SVG accessibility and the explicit collision extension.
All nine unchanged upstream Diagram RSpec examples pass with mise Ruby 4.0.10.

```bash
RUBY="$HOME/.local/share/mise/installs/ruby/latest/bin/ruby" make spec-linked-diagrams
make lint
make test
make build
make spec-logos
make spec-alys
make inventory
```

[Verification receipt and policy assessment](../receipts/linked-diagrams/README.md)
run both actual implementations and record eight executed source and eight native
cases against the pinned source oracle. The input closure includes the source
library/template, native source/dependency, fixtures, collectors, configuration
and the staged railroad_diagrams/REXML libraries. Locale is explicit UTF-8;
without it the isolated Ruby process correctly rejected the Unicode fixture.
No assertion or fixture was weakened. Four canonical rows gained partial status
and evidence through Porting; original TSVs remain unchanged.

Typed reconciliation remains `partial` under Ruby's discovery-only contract.
The [recorded Diagram mapping projection](../receipts/linked-diagrams/reconciliation.json)
retains qualified-name/owner normalization gaps and ambiguous native class
reopenings. These are explicit structural limitations: the reviewed references
and executable contract identify the implementation directly. No callable surface
or whole-class mapping success is inferred from the receipt.

Final gates: lint 192 files; default and Logos suites 1,350 examples each; build,
Alys, canonical inventory and the linked-diagram matrix pass. Source/dependency
pins are unchanged. Follow the main plan for the next feature phase; the resolver
re-audit remains deferred and Set storage is unchanged.
