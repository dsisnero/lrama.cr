# Mixed-reference warnings — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Completed 2026-12-12. Previous: [token warnings](token-redeclaration-warnings.md).
Next completed feature: [implicit-empty diagnostics](implicit-empty-warnings.md).

## Behavior and implementation

`Warnings::MixedReferences` classifies existing action Reference objects and
accumulates positional/named usage under `rule.original_rule || rule`. It emits
one full original-production comment when both styles appear. Dollar, location
and index references participate. A resolved LHS name of `$` uses the original
character-indexed lexeme to distinguish named aliases from special forms (`$$`,
`$<tag>$`, `@$`, `$:$`). Quotes/comments stay owned by the existing reference
parser; no second regex scanner or binding pass is introduced.

Groups use Rule object identity, preserving Ruby Hash key semantics despite
native Rule's value equality/hash. Distinct equal-valued productions remain
separate; midrule actions with the same original object share usage. Insertion
order and original Rule `as_comment` determine diagnostic order and text. History
is local to each invocation and warning calls do not mutate actions/references.

The component respects the general warnings flag and runs after implicit-empty
warnings, before name conflicts. Token redeclarations remain independent of the
flag and are still dispatched first. Native action/codegen syntax is preserved.

## Evidence

- Sixteen cases ported from unchanged upstream `mixed_references_spec.rb` plus
  thirteen additional parsed cases initially had 16 failures among 29 examples.
  They now pass, including named/positional/special LHS forms, tags, locations,
  address-of locations, index references, zero, bracketed aliases, Unicode,
  comments/quotes, distinct productions and multiple midrule actions.
- Three native object/classification cases cover equal-valued distinct Rules,
  separate versus identical original-rule groups and unsupported/unclassified
  Reference objects. Two CLI cases cover off/on status zero, empty stdout,
  generated parser output, stderr routing and order after token warnings:
  34 native cases total.
- `make spec-mixed-warnings` compares 61 full observations in both frontends:
  29 parsed grammars with each flag value plus three synthetic identity cases.
  Every raw logger call/rendered byte, full prepared Rule/action/reference field
  snapshot, original-rule ID, repeated-call reset and unchanged snapshot result
  is compared. Dispatcher messages/output are compared separately and unfiltered.
  The synthetic source rules-only harness avoids mutating its prepared frozen
  rule array; native mutable arrays remain an established separate boundary.
- The same target generates a native mixed-reference parser in both frontends,
  checks exact CLI warning/stderr, compares generated source and executes all
  four frontend/generated-lexer combinations (semantic value 14, parse status 0).
- The unchanged focused source spec passes 16 examples using installed mise
  Ruby/RSpec, `RUBYLIB=lib:spec` and isolated Git configuration. The locked full
  source bundle remains unavailable; this is focused evidence, not full signoff.

## Gates and boundaries

Lint (184 files), default/Logos specs (1,132 each), build, generated Logos
integration, Alys and regex inventory pass. Token-warning, Rule-value,
reference-quoting and action-binding paired regressions pass. Source checkouts,
dependency pins, shared formatters, reference objects and discovery vocabulary
are unchanged. Runtime C output is outside the native target.

Ten component class/method rows are ported, retaining existing regex owner IDs;
aggregate Warnings constructor/dispatcher rows remain partial. In particular,
remaining warnings, including NameConflicts, still need current source evidence.
No complete Warnings-class or malformed manually constructed grammar claim is
made. The native-only unsupported-reference case bounds classification without
expanding the parser's supported reference syntax.
