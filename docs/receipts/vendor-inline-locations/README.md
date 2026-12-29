# U0 progress: logical inline ranges and shared saved reductions

Implementation is on `chore/vendor-main-update`, following `e5d1113`.
Normative source is frozen at `15a5a018d11f59d04503b7591ce716d35f2bb565`;
the ordinary vendor remains `6e5d75d`. This component does not close U0, update
the vendor pin, migrate the ledger or qualify a main/core/ergonomics merge.

## Behavior

`Inline::Program` now carries pure logical range calculations, location operands,
ordered definitions and dependency replay. An inline call retains its logical
range after its physical RHS is expanded. A custom `@$` needed by a later
midrule travels through the saved reduction. Pure default calculations can run
in that midrule; user actions cannot be replayed with them. Empty ranges use
the preceding logical end, with the parser's initial location before the first
component. Native generated code does not read array[-1] for that initial range.

Reachable template alternatives determine location use, including an alternative
which only later uses locations. An unused location template does not change the
lexer signature. The traversal enforces the source's 200-symbol instance limit
with an error; hitting the limit never becomes a successful absence result.
Higher-order/overloaded binding remains part of the open dependency below.

Generated `Inline::StackAction` nodes retain identity across later alternatives.
The resolver caches their builders; normalization emits a shared rule ID once,
and its original-rule provenance stays with the first common prefix. Ordinary
user midrules remain separate. Rewriting a generated action preserves its kind.

Within logical inline plans, empty values read by the enclosing action/midrule
use a zero operand.
The C renderer copies initialized static `YYSTYPE` storage, matching the source's
whole-value initialization. The native renderer uses declared primitive zero
values. Actual consumers qualify untyped/typed Int32 and Bool; broader primitive
literal renderings are not separately certified here. Native zeros requiring an
unqualified type, including inline-only nominal types, report an explicit error.
Ordinary-rule defaults, inferred tags and the new library still need integration.

Source evidence: `grammar/inline/action.rb`, `inline/resolver.rb`,
`parameterized/resolver.rb`, `Grammar#inline_locations?`, and
`RuleBuilder#process_rhs`/`Grammar#normalize_rules` at the frozen revision.

## Red

Fresh preflight, lint 227, default 1,664 and isolated inventory 1,982 pass.
The original required stdlib target still has three examples / one runtime error.

- [Location Red](location-red.txt): the source C consumer passes; native
  preparation rejects the missing logical-location assignment transport.
- [Traversal bound Red](bound-red.txt): one maintained example fails because
  preparation accepts the oversized instance. The actual source rejects it with
  `Expansion of parameterized rule 'pass' exceeds 200 symbols` (source diagnostic
  uses backticks around the rule name).
- [Shared-prefix Red](shared-red.txt): the source parser executes correctly;
  native/source production-shape equality rejects duplicated saved reductions.
- [Empty-value Red](zero-red.txt): source C prints zero and the correct empty
  range; native preparation incorrectly reports a following-component reference.

These are behavior failures after the producer compiled. Draft harness failures
(a Logos import inside a module and a scalar-source fixture retaining a union
member assignment) were corrected before the final matrix and are not Reds.

## Green and checks

Run `make spec-vendor-inline` with `VENDOR_INTAKE_SOURCE` pointing at the exact
frozen checkout. The target checks its SHA. Every source executable must match
the maintained fixture output. Both native frontends' C projections must retain
the complete source production shapes and execute identically using source
tables/output. The actual Crystal parsers use native tables and run under both
generated lexer backends. Executions are checked with a 30-second timeout.

The matrix contains 27 source C controls, 54 native C action projections and
108 native parser configurations. To avoid recompiling the runtime per fixture,
the native programs run in four executables, each containing isolated fixture
modules; only their known runtime/Logos imports move to the top level, under the
same flags. Grammars, actions, expected outputs and all comparisons are retained.
The reuse fixture parses twice with the same native parser object.

The added fixtures cover custom/default/location-only calls, empty ranges and
values, dependency-only replay, adjacent and nested calls, later-only location
alternatives, shared saved prefixes with both continuations, a nonparameterized
nested successor and implicit defaults after empty expansion. Eighteen new normal
specs retain structural, replay, unused-template, bound and shared-rule contracts.

Final console receipts and [gate exits](gates.json) record lint 228,
default/Logos 1,682 each, the generated matrix, unchanged parameterized/registry
controls, real inventory 1,982 and build. The required stdlib target remains Red;
there is no skip, pending or allow-failure conversion of that target. Archive
copies remove terminal colors/trailing whitespace; originals remain in owned
`temp/vendor-update-logs/` files.

## Subsequent U0 work

The subsequent [binding receipt](../vendor-parameterized-binding/README.md)
records repaired arity/binding/tag behavior and the promoted tagged control.
The next step recorded at this checkpoint was arity/last-definition Reds. A bare terminal
`helper`, `helper(A)` and `helper(A,B)` must select different applicable entries;
the source's normalized RHS is `helper A B A` when the two-argument definition is
`Y X`. Later ordinary definitions must shadow inline definitions of the same
name/arity. Then port forwarding/tag inference, higher-order binding and cycle
ancestry, finish default/conversion/nominal-type and C diagnostic-directive checks,
and update the stdlib. Promote the repaired original tagged fixture into normal
gates only after its integration passes.

All vendor/Racc/PSLR pins, ordinary parity counts and existing native-extension
boundaries remain unchanged. No ledger decision or completion policy is edited.
U0's remaining source/identity review, real migration and full main qualification
are still required before forward merges.

## Ergonomics handoff refresh

The implementation is published on `chore/vendor-main-update` at `bc1e6a5`.
This branch only mirrors its handoff/receipts; no product code is forward merged.
Root preflight, lint 283 and default 1,930 pass. [Root gate receipts](root-gates.json)
retain the known store/export inventory mismatch; isolated inventory passes 1,982.
The shared root ledger and original stash remain preserved. Main/core/vendor pins
are unchanged; the active next step is the arity/last-definition regression.
