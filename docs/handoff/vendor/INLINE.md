# U0 typed inline/standard-library bridge: integrated

The [typed stdlib receipt](../../receipts/vendor-typed-stdlib/README.md) records
source-derived Red/Green and the integrated checks on `chore/vendor-main-update`.
Normative source is frozen `15a5a018`; the vendor submodule remains `6e5d75d`.
The exact nine-production graph and repaired original tagged equivalence both
run in normal discovery. `make spec-vendor-intake` remains an explicit strict
acceptance target and is Green.

## Integrated scope

Saved values and side effects, logical/custom/default locations, shared saved
reductions, arity/shadowing, rule-valued binding, common tags, instance identity
and reserved names remain qualified at their recorded boundaries. Structured
zeros, numeric conversions, implicit aliases/defaults, inline-only nominal
class/struct channels and C source directives now integrate with the frozen
stdlib. Both frontends and generated lexer backends exercise empty/nonempty,
overload, nested/alias, rejection, enabled recovery and reuse consumers.

Prior receipts retain their original checkpoint scope:
[actions](../../receipts/vendor-inline-actions/README.md),
[locations](../../receipts/vendor-inline-locations/README.md),
[binding](../../receipts/vendor-parameterized-binding/README.md),
[identity](../../receipts/vendor-instance-identity/README.md),
[forwarding](../../receipts/vendor-inline-forwarding/README.md).

Native checked numeric widths, nominal zero/nullability/conversions and
qualified/generic type syntax remain explicit boundaries. Old expression,
Binding/cache and rule-metadata adapters are retained. This is scoped generated
runtime evidence, not blanket latest-source API parity or vendor-update closure.

## Next

Return to [U0](U0.md): review the ten ported retirement candidates, starting with
lexer trivia and omitted/creation-ordered IELR isocore groups; establish latest
analysis/table Reds, complete the full identity/behavior review and real Porting
migration, then qualify main before forward merges. No source pin, ledger
migration, main/core/ergonomics merge or E2 advance is qualified by this receipt
alone. Preserve the root shared store and original stash.
