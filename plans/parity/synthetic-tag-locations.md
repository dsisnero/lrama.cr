# Locationless synthetic tag contracts (complete)

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

Native Base stores an optional location and defaults it to nil; Tag inherits that
constructor. Explicit action-reference tags now omit a location instead of borrowing
the containing action site. `location`/`loc` preserve nil; no fabricated occurrence
is created. Located lexer tokens and action code retain their actual source sites.

## Red and Green

The first `crystal spec spec/synthetic_tags_spec.cr` failed because Tag.new needed
a location. Making Base's location optional turned the constructor case Green.
The added reference test then failed because an explicit tag retained the action
site. Constructing the synthetic Tag without that site made it Green. Three
additional focused specs cover located equality/member/provenance, checked native
coordinate access, and cached reference tags from locationless UserCode.
All five cases pass. Collector setup/compiler/lint corrections are not feature Reds.

## Located consumers and paired evidence

Native `location!` checks the precondition for consumers that need a real source
occurrence. Parser token-to-node construction, merged spans and error generation
use that guard; Node locations remain required. Optional resolver definition sites
and raw rule metadata retain nil where permitted. Existing lexer tests now request
`location!` before coordinate assertions rather than assuming a nonnil getter.
Located assertions and complete diagnostic fixtures retain their original values.

`make spec-synthetic-tags` compares 41 complete observations per frontend: twelve
Tag constructors across omitted/nil/located sites and four values (including Unicode
and an empty member); eight located/locationless reference scans including quoting,
comments, explicit tags and location/index references; four PrinterCode translations;
one complete located invalid-reference diagnostic; eight complete lowered grammars
and eight complete LALR/IELR state graphs. Lowering covers ordinary, parameterized,
inline and midrule action tags. Payloads retain complete token sites, class/text,
member/display/equality/cache identities, every reference's type/name/number/index/
tag/span, raw/resolved rule metadata, symbol tags, kernels/closures, transitions,
reductions/lookaheads and defaults. No fields or object displays are normalized.

The type-registry phase's two formerly divergent prepared-midrule snapshots now
match its full source fixture. Its integration gate checks that exact source
payload in both frontends. The original native fixture and archived receipts stay
as historical evidence; their hashes/counts are not rewritten. The new phase
establishes nil tag provenance directly and retains all lowering fields.

## Execution and remaining bounds

Four source C parses and sixteen native parses across both frontend/generated
lexer modes compare full stdout. Ordinary actions yield 14; parameterized actions
24; inline and midrule actions 16. Source C uses union-member tags and native code
uses explicit Int32 references. Every program compiles/runs; generated language
syntax differs and text identity is not claimed. Execution is separate from the
41 direct verification observations.

Coordinate access or invalid_ref on a locationless native token raises the explicit
`Token has no source location` guard; Ruby dereferences nil and raises NoMethodError.
This exception class/message boundary is intentional and covered by native guard
tests, not counted as shared error parity. The located invalid-reference diagnostic
is compared in full. Subclass-specific constructors (Int/Empty), dynamic inputs,
Ruby freezing/wider numeric domains and broader token/Grammar APIs remain partial.
Fourteen reviewed rows stay partial; Tag#member's historical claim is unchanged.
Resolver selection re-audit stays deferred.

## Gates and next

All gates pass: lint 204 files and four audit helpers; default/Logos 1,420 examples
each; generated lexer, build and Alys. Existing token/source-location/declaration/
terminal and action/raw-lowering/type-registry gates pass with original located
payloads, including declaration execution. Diagnostics compare 106 complete library
observations and 34 CLI workflows per frontend; generated diagnostic programs pass.
Runtime replay passes 192 native parses and six source C hook-trace oracles.
Unchanged upstream lexer/UserCode/Grammar/Parser RSpec passes 286 examples.
Inventory validates 1,982 rows plus typed reconciliation/worklist, retaining the
baseline 17 test-provider report warnings. Source/default native/Logos verification
and scoped eligibility pass 41 observations each without a ported transition.
[Archived Red/Green, receipts, execution and gates](../receipts/synthetic-tags/README.md).
Next: [locationless empty-production tokens](locationless-empty-tokens.md), starting
with the missing no-argument Empty constructor, then nullable lowering and execution.
