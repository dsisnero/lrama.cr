# Programmatic type declaration registry (complete)

Source `Grammar#types=` now has a typed native setter preserving the supplied
array and shared Type records. Type records retain reader-only IDs/tags; replacing
an array entry supplies a new record. `add_type` appends to the current array and
returns it, retaining the tag and allocating an Id from the supplied source token.
Native also accepts an Id through its existing convenience adapter.

## Red and Green

The first `crystal spec spec/type_registry_spec.cr` failed with undefined `types=`
at the replacement-array assertion. A typed property made the two identity and
clear/reappend cases pass. Five further specs cover nil record replacement,
post-prepare projection independence, generated parameterized types, terminal
rejection, and native synthetic tag location. Collector syntax/setup failures and
an initial display expectation were not contract Reds; the terminal assertion now
compares the complete error against the actual Id display, as the source does.

## Tagged lowering, states and boundary evidence

`make spec-type-registry` compares 39 complete shared observations per frontend:
five direct storage/record/helper/projection cases; fourteen preparation snapshots;
sixteen full LALR/IELR graphs; and four complete error snapshots. Cases cover
reversed last-wins declarations, clear, nil record replacement, appended nil tags,
accept-rule tagging, parameterized generated tags, inline expansion, midrules,
missing names and terminals. Full snapshots retain declaration order and token
sites, shared identity flags, resolved symbol tags, normalized rule IDs/raw and
resolved symbols, action references, locations, nullability, precedence, lineage,
and all ordered kernels/closures, transitions, reductions/lookaheads and defaults.
Error fixtures use an Id subclass with deterministic display; default object
addresses are neither stripped nor equated. Native's normal terminal Id case
separately checks the exact live-display error and unchanged token tag.

The two full prepared midrule snapshots expose a pre-existing boundary: Ruby's
explicit action-reference tags have nil locations; native tags retain their
containing action location. Both complete snapshots are frozen separately for
source/native and checked by integration. They are excluded from the shared 39
receipt counts, with no field normalization. The midrule state graphs agree and
remain in the shared scope. Registry tag tokens/sites and reference tag values,
indices and spans agree in the supported domain. This phase makes no claim of
complete synthetic tag metadata parity.

## Execution and remaining bounds

Four source C programs and sixteen native parses across both frontend/generated
lexer modes compare complete stdout. Reversing duplicate tags yields 14;
clear/reappend yields 24; parameterized and inline edits each yield 14. Source C
has only the valid union member: obsolete declaration tags must be replaced or
reordered for its generated actions to compile. Native actions use native explicit
Int32 references. Generated language syntax differs and source text is not equated.
Execution is separate from receipt counts.

Replacing the registry after one prepare leaves existing symbol tags, normalized
rules and lookup storage unchanged. Repeated prepare, automatic invalidation,
dynamic/nil records, foreign ownership and arbitrary integer domains remain out
of scope. Three reviewed root/method rows stay partial; existing historical Type
and resolver claims are unchanged. The deferred resolver selection audit remains.

## Gates and next

All gates pass: lint 203 files and two audit helpers; default/Logos 1,415 examples
each; generated lexer, build, Alys, identity, parameterized and builder integration.
Runtime replay passes 192 native parses and six source C hook-trace oracles;
unchanged upstream Parser/Grammar RSpec passes 196 examples. Inventory validates
1,982 rows and typed reconciliation/worklist, retaining its baseline 17 test-provider
report warnings. All three verification checks pass 39 shared observations;
scoped eligibility passes without applying a ported completion.
[Archived Red/Green, full boundary evidence, receipts and gates](../receipts/type-registry/README.md).
Next: [synthetic tag locations](synthetic-tag-locations.md), starting with the
missing locationless constructor and explicit-reference nil-location Red tests.

## Subsequent resolution

The [synthetic-tag phase](synthetic-tag-locations.md) resolves the nil-versus-action
reference-tag site difference. Current integration checks both full midrule
snapshots against the source fixture. This page and its archived native fixture/
receipts retain the original phase's observations and counts as history.
