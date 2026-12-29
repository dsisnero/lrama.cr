# U0 progress: saved inline action values

This is a component checkpoint in the **open** vendor update, against frozen
source `15a5a018d11f59d04503b7591ce716d35f2bb565`. It does not qualify the vendor
pin, migrate inventory or close the typed-inline/stdlib dependency.

## Contract and implementation

An inline statement action which assigns `$$` executes once. Repeated references
read its saved result. Sibling prefixes execute in order; nested prefixes run
before the enclosing action. A later midrule which reads the value requires a
generated reduction to carry it on the semantic stack. A midrule which does not
read it does not move the inline side effect earlier.

`Inline::Program` keeps user text, original source spans, explicit value operands,
ordered prefixes, default whole-value copies and saved stack operands separate.
Its C projection uses `YYSTYPE`; the Crystal renderer consumes the operands
directly. It never parses generated C to recover native semantics. Reference
clones leave source templates intact. Parameterized inline definitions accept their declared tags, and
union tag checks and illegal following-reference checks remain enforced.

Source: `grammar/inline/action.rb`, its `expanded_action.rb`/`stack_action.rb`
helpers, `inline/resolver.rb`, and `parser.y` in the frozen checkout. The current
old-pin expression-only inline contract remains on its existing path. Mixing
that expression path into a saved statement plan is explicitly rejected pending
the reviewed migration; existing assertions and old-pin oracle fixtures remain
unchanged.

## Red evidence

- Fresh baseline: inventory preflight, lint 225, default 1,646 and real inventory
  1,982 pass. `make spec-vendor-intake` has its recorded three examples / one
  error: untyped `preceded` cannot translate `$$`. No setup failure is counted.
- [Repeated-result Red](once-red.txt): latest-source C returns `value=28`,
  `ticks=1`, `status=0`; generated native code instead pastes the statement action
  twice inside a value interpolation and fails to compile. This is a generated
  program contract failure after the generator itself compiled successfully.
- [Union-tag Red](tags-red.txt): 11 examples / one assertion failure; the new
  saved-value path initially failed to reject the missing tag. The latest-source
  parser independently rejects it with `Tag is not specified for inline rule
  'ticked'`.
- [Call-site provenance Red](span-red.txt): 18 examples / one failure; the saved
  reduction pointed at definition line 2 instead of call line 4. Latest-source
  inspection confirms call line 4; the action body retains definition line 2.
- [Saved-midrule Red](saved-red.txt): the source C parser passes `mid=14`,
  `value=18`, `ticks=1`, `status=0`; native preparation rejects missing structured
  stack transport. This is the intended behavior failure, not setup.

The declared-inline-tag example also recorded a native TAG parse error in the
initial unit run. The unrelated draft source-line expectation and invalid nested
argument-tag fixture in that run were test-adapter mistakes, not parity Reds;
neither is used as behavior evidence here.

## Execution checks

Run from `chore/vendor-main-update` with the qualified Porting environment from `docs/porting.md`, the root
absolute `CRYSTAL_CACHE_DIR`, and `TMPDIR` under root `temp/`:

```sh
VENDOR_INTAKE_SOURCE=/absolute/path/to/frozen-15a5a018 make spec-vendor-inline
```

The target verifies the exact source SHA. Twelve fixtures exercise repeated
reads, siblings, nesting, aliases, following positions, an unused result, parser
reuse, saved/nested/empty/sibling midrules and a deferred side effect. Each runs
the unchanged latest-source C model, both native frontends' C action projections,
and both frontends with both generated lexer backends. The C projection harness
first requires identical production shapes, then uses the source's tables and
output renderer with the native action projection. Every executable must match
the maintained expected output; executions have a 30-second timeout.

There are 12 source C executables, 24 projected C executables and 48 Crystal
configurations. The reuse fixture parses twice on the same native parser object.
Eighteen maintained normal specs additionally check source-template/spans,
comment/string reference exclusion, union/following-reference assertions and
absence of free inline locals in generated midrule actions.

The [full integration matrix](gates.json) and the later
[provenance-fix gates](span-gates.json) record command exits/timings. The latter
reruns normal/default/Logos, the affected saved-value generated consumer, inventory
and build after the metadata repair. The full 12-fixture matrix precedes only that
metadata correction; it is not represented as a second full matrix run.
Archive copies strip terminal colors and trailing whitespace; original logs
remain under `temp/vendor-update-logs/`.

## Subsequent work

This checkpoint left logical locations and empty defaults open; their subsequent
[range/shared-reduction receipt](../vendor-inline-locations/README.md) records
new coverage. Pass-through tag inference, arity-aware binding and cycle ancestry, explicit conversions and the latest
standard library are incomplete. Native semantic type registration for types
used only by inline locals, and exact source C diagnostic directives, also remain
unqualified; the executable cases here use native primitive values/C union tags.
Native zero types outside qualified primitive channels still report an error.
The original tagged equivalence is now repaired and normal; the stricter
[latest-library graph](../vendor-parameterized-binding/README.md) remains a
required Red. Syntax/saved-value Green does not substitute for integration.

The logical-location next step recorded here was completed in the subsequent
receipt. Arity/binding/forwarded tags also pass in the subsequent binding
receipt; instance identity and the latest library are now next. Continue
the active [INLINE packet](../../handoff/vendor/INLINE.md), then U0's source review, real
ledger migration and main qualification. Source/vendor/Racc/PSLR pins and ledger
counts are unchanged; no new completion decision is claimed.

## Ergonomics branch handoff refresh

The implementation is published on `chore/vendor-main-update` at `e5d1113`.
This branch only mirrors receipts/handoff status; it does not merge that code.
Root preflight, lint 283 and default 1,930 pass. Root inventory retains the known
shared store/export mismatch; the isolated update inventory passes 1,982 rows.
[Root gate receipts](root-gates.json) retain the nonzero result without resetting,
replacing or editing the preserved root ledger or stash. Main/core/vendor pins
remain unchanged. The next action is the logical-location consumer in INLINE.
