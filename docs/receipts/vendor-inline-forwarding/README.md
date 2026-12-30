# U0 progress: pure inline value forwarding

This follows instance checkpoint `a043d8d` on `chore/vendor-main-update`.
Normative source remains frozen `15a5a018d11f59d04503b7591ce716d35f2bb565`;
ordinary vendor remains `6e5d75d`. U0 remains open.

## Behavior and boundaries

`Inline::Action#forwarded_position` in the frozen source distinguishes a plain
value pass-through from a computation. The native structured action model now
uses the original value slot when no explicit tag is given or the explicit tag
has the forwarded value's member. Alias references, value-reading midrules,
nonfirst forwarded positions, nested calls and the caller's default value retain
that slot rather than adding an empty saved-result reduction.

A different explicit member retains its assignment and saved result; side effects
retain their code and saved result. These controls cover C projection and graph
structure. Full native cross-member scalar conversion is not certified by them:
that needs a separate real-parser Red and implementation. The old expression-only
adapter, ordinary explicit-action projections and public type metadata are
unchanged. Empty ordinary defaults, nominal inline-only types, source diagnostic
directives and the frozen standard library still require integration.

## Red and Green

The preceding checkpoint's normal/frontend/generated/inventory gates supply the
fresh baseline. `crystal spec spec/vendor_inline_forwarding_spec.cr` is initially
[five examples, three contract failures](red.txt): unnecessary saved reductions
for an aliased pass-through and a nonfirst forwarded value, plus nested temporary
assignments instead of forwarding the caller's initial value. Different-member
conversion and side-effect controls pass. A nullable-string expectation was fixed
before recording Red; it is not counted as a behavior failure.

[Green](green.txt) retains all five assertions. The corresponding [source
inputs](source-cases.json) and real frozen-pipeline [observations](source-controls.jsonl)
record all five expected graphs and C actions. Reproduce from the candidate
checkout, with `oracle` set to the frozen source directory:

```sh
ruby scripts/audit/vendor_inline_forwarding.rb "$oracle" \
  docs/receipts/vendor-inline-forwarding/source-cases.json
```

Two additional real-parser fixtures exercise alias/midrule transport and nested
forwarding with exact values and midrule counters. The shared source/native
harness also requires exact production shapes, preventing a semantically passing
parser with extra reductions from claiming this contract.

## Integration and next step

Lint checks 231 files; default and actual Logos each pass 1,712 examples.
The matrix passes 39 source C controls, 78 C action projections and 156 native
parser configurations. [Gate exits](gates.json) and console files record these,
source/native generated-runtime, parameterized, registry, type-registry,
isolated inventory and build checks. Archive copies remove terminal colors and
trailing whitespace; originals remain in owned `temp/vendor-update-logs/` files.

The required `make spec-vendor-intake` stays Red for the exact latest-library
nine-production graph: four examples, one graph failure, zero setup errors.
The repaired original tagged equivalence remains in normal gates.

Next add real-parser Reds for an empty ordinary typed instance returning zero
and a forwarded `Int32` used as `Float64` before an alias-reading midrule. Complete
default/conversion, inline-only nominal type and C diagnostic integration before
installing the frozen stdlib and qualifying empty/nonempty, overload, recovery
and reuse consumers. The [active packet](../../handoff/vendor/INLINE.md) owns the
ordered checks. Full source/identity review, real migration, main acceptance and
main → core → ergonomics forward integration remain required.

No vendor/Racc/PSLR pin, ledger decision/export, parity count or native-extension
boundary changes. The root shared store and original stash remain preserved.

## Subsequent typed-library integration

The [typed stdlib receipt](../vendor-typed-stdlib/README.md) completes the bridge
recorded as pending above: the exact library graph is Green and normal, alongside
real default/conversion, nominal, compiler-location and library consumers. U0's
source/identity review, real migration and main qualification remain open.

## Ergonomics handoff refresh

Implementation is published on `chore/vendor-main-update` at `950d98c`
(after binding `86ae813` and instance identity `a043d8d`). Commands and product
spec paths above refer to that isolated candidate checkout. This branch mirrors
handoff/receipts only; it does not merge that code or advance E2.
Root preflight, lint 283 and default 1,930 pass; [root gate receipts](root-gates.json)
retain the known shared store/export inventory mismatch. Isolated inventory
passes 1,982 rows. The root shared ledger and original stash remain preserved;
main/core/vendor pins are unchanged. The next action is the empty ordinary default
and native cross-member conversion Reds in the active INLINE packet.
