# U0 Binding node reconstruction assessment

Status: bounded method assessment complete; full U0 and broad declaration claims remain gated. Work is isolated in `temp/vendor-main-update` /
`chore/vendor-main-update`; root ergonomics mirrors documentation. Frozen source
is `15a5a018d11f59d04503b7591ce716d35f2bb565`; canonical vendor/export stay `6e5d75d`.

## Source/native contract

Frozen `lib/lrama/grammar/binding.rb` and the parameterized/inline examples in
`spec/lrama/grammar_spec.rb` (rule-valued arguments, shadowing and located arity
errors) control the assessment. `src/lrama/grammar/binding.cr` already implements
the supported source path, including inlined equivalents of private helpers.
The broad repository wiki describes an older node API; the frozen implementation
explicitly preserves nested call aliases, tags and locations.

No supported behavior mismatch was found and no production code changed. This is
an assessment/characterization phase, so no behavioral Red is manufactured. The
focused command passes both the existing native legacy-adapter example and the
complete paired corpus. Source-compatible observations always supply the actual
Parameterized::Resolver. The existing native two-argument constructor and its
resolved-name formatting remain an explicit legacy extension, tested separately.

## Complete observations and ownership

All 183 observations compare complete input and returned node trees, token classes/
values, aliases, locations, inline ancestors, call expression/size, raw caller
argument-name formatting and exact located resolver error messages. Reference
indices independently encode input node, token, tag, location and argument-array
ownership; newly allocated wrappers are distinguished from shared input objects.
Repeated resolution must allocate fresh wrappers where source does, while
unmapped symbols retain their exact original node. Input trees remain unchanged.

The matrix covers symbol and rule-valued parameters, nested calls through three
levels, both formal alias choices, tagged/untagged calls, character literals,
0–3 applied arguments, rule-name fallback/shadowing, duplicate/missing/excess formal
bindings, shared actual nodes and caller-owned nested templates. Additional
controls mutate parameter/actual arrays and resolver definitions after binding,
mutate an actual call's shared argument array, use an empty formal alias and
verify that caller templates are not rebound by the callee. Located errors use
actual source resolver methods, not mocks. Parser/registry/generated C/native
consumer gates are required separately before completion.

## Boundaries and migration

Ten method projections are reviewed within valid Ident formals, Symbol/InstantiateRule
value nodes, normal native-width locations/numeric domains and the resolver-aware
source path. Unknown/malformed AST classes, arbitrary token/Hash/subclass/reflection
behavior, unbounded coordinates/integers and unrestricted custom mutation domains
are not certified. Node sizes remain constructor snapshots even when exposed
argument arrays are later edited; the corpus retains that source behavior.

The three broad namespace/type rows keep their historical imported statuses;
those statuses do not imply fresh verification or whole-class completion. They
remain pending until separately reviewed. No canonical migration or forward merge
is authorized by this bounded assessment; E2 stays paused. Prior stores, receipts
and original stash remain preserved. Source RSpec retains its one Bison 3.8+
compatibility pending on host Bison 2.3.

## Acceptance and real rehearsal receipts

All [16 applicable acceptance commands](gates.json) pass with [complete logs](gates/):
lint 260, default/actual Logos 2,802 each, both complete 183-record source/native
collectors, 74 current-source CLI parameter workflows/twelve direct resolver cases,
inline recursion, complete rule/registry controls, 65 current type observations,
37 shared registry controls plus two raw-tag bounds, 82 actual source C inline/
stdlib parsers and both native generated backends per frontend, params/lifecycle,
build/preflight and canonical inventory (1,982 rows/17 known warnings).
The declaration/rule registry gates preserve their documented ordinary-pin action
controls and explicit current-source location/error adapters; the actual frozen
source inline/stdlib and direct Binding collectors are independent of those adapters.

[Real commands](policy/commands.json), [template](policy/template.json),
[effective configuration](policy/config.json) and [exported row excerpts](policy/reviewed-export-rows.json)
retain revision-checked updates, verification, dry-run completion, completion,
export, audit and stale review. The ten Binding methods each have actual source
and native checks collecting/executing/passing all 183 observations; thirteen prior
contracts are reverified and completed after profile/test inputs change.
The new `resolve_rule_name` source row alone moves from missing to ported. Broad
namespace/type rows have reviewed pending notes and retain historical imported
statuses without new completion policies or class-level verification.

[Audit](policy/audit.json) passes 4,052 rows with 35 known provider reports; these
structural warnings do not prove behavior. Real statuses are 241 ported, 1,357
partial, 233 intentional divergences, 41 skipped and 2,180 missing. The
[stale review](policy/stale.json) records 23 bounded policies, eleven certified
original claims and 323 pending. Next are the three broad Binding namespace/type
claims; supported method projections do not silently certify them. [Active packet](../../handoff/vendor/ASSESSMENT.md).

The [five final workspace checks](final-gates.json) also pass: isolated canonical
inventory and root preflight/lint/default specs/inventory, preserving root lint
283, 1,930 examples and the configured 1,982-row inventory/17 known warnings.

Isolated qualification commit: `853743119871592ad6a18633e89a9cfcb8b663ec` on `chore/vendor-main-update`.
Root mirrors documentation only; no branch merge or canonical vendor migration.
