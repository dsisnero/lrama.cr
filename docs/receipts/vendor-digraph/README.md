# U0 generic Digraph identity and SCC qualification

Status: bounded generic checkpoint complete; full U0 assessment and canonical migration remain gated.
Implementation is isolated in `temp/vendor-main-update` / `chore/vendor-main-update`.
Root ergonomics mirrors documentation. Isolated implementation commit:
`9a34dc8e947fed6b8f62962b8b64b00238f9f821` (pushed and synchronized). Frozen source is
`15a5a018d11f59d04503b7591ce716d35f2bb565`; canonical vendor/export remain `6e5d75d`.

## Contract and source evidence

Frozen `lib/lrama/digraph.rb` and `spec/lrama/digraph_spec.rb` are normative.
The source constructor retains the root array, relation and base hash; bookkeeping
and result hashes inherit the base hash's identity mode. Private SCC closure stops
on object identity. Generic propagation is iterative, preserves ordered Array
union results, shares the completed component's Array result and caches solved
nodes across repeated `compute` calls. The broader repository wiki describes an
older equality rule; the local frozen code and its new identity example control.

The native equivalent is `src/lrama/digraph.cr`, consumed by read/follow sets,
read/follow provenance, follow-kernel items and always-follows relations in
`src/lrama/states.cr`. These production nodes are `State::Action::Goto` references.
The phase qualifies the generic constructor, compute, traversal and private SCC
closure projections; it does not complete the whole Ruby class.

## Red and Green

The ported upstream two-node identity example and inferred three-node equal-node
cycle both failed: native collapsed distinct empty Array nodes into one value key.
After inheriting the base hash's identity mode, the two-node example passed but
the three-node cycle still failed with [7, 7, 5] instead of [7, 7, 7]. Native value
equality stopped component closure prematurely. Matching reference identity
(and native immediate-value identity) fixes that second failure. Focused Green
passes nine specs, including the full paired matrix below; no assertions were
removed or normalized around the failing component.

## Complete source/native observations

The committed source oracle has 12,778 actual observations. Its 532 graph shapes
are every directed graph with up to three nodes (including self edges) plus the
mapped eight-node upstream ordered-component example. Each shape runs both
ordinary integer keys and distinct equal reference keys, both root orders, both
successor orders, and three attribute forms: native-width scalar integers,
ordered mutable Arrays and source Integer bitmaps adapted to native Sets at
positions 0, 64 and 130. All 12,768 complete records retain result key insertion
order, values, result hash identity mode, repeated result identity and (for
Arrays) complete alias groups and sharing with original base values.

Six observable API controls cover retained root/relation/base objects, cached
results plus newly added roots, mutation of identity-key contents, both mixed
base/relation hash modes and Array result mutation/aliasing. Four deep controls
execute complete 10,000- and 100,000-node chains/cycles against actual source and
native code, checking every propagated value, the complete key order and repeated
result identity. Large results are asserted fully in the collectors and retained
as bounded summaries. The normal suite includes both upstream and inferred Reds;
the paired matrix is a source-derived characterization, not a copied upstream test.

Both native build modes reproduce the complete oracle. All [21 applicable
acceptance commands](gates.json) pass with [complete logs](gates/): lint 258,
default/actual Logos 2,801 each, exact source graph/Context tables, current analysis,
80 source C/320 native table consumers, 352 unit table/export configurations,
164 identical native unit renders, 40 C/160 native unit consumers, annotations,
transitions, conflicts/reports, parameters/lifecycle, six source C runtime traces,
typed values, 82 inline/stdlib C parsers with both generated backends per frontend,
build, preflight and canonical inventory (1,982 rows/17 known warnings).
These checks exercise the parser consumers separately from pure graph equality.
[Five final post-document gates](final-gates.json) also pass: isolated inventory
and root preflight/lint (283 files)/default specs (1,930)/configured inventory.

## Native and migration boundaries

Native Value keys and Hash equality follow Crystal; arbitrary Ruby hash/eql?
overrides, reflective field mutation, subclasses, custom attribute algebras and
unbounded integer/graph domains are not certified. Source Integer bitmap/Set
comparison is an explicit value adapter; it does not claim Integer/Set object
identity equivalence. Ordered Array aliasing is compared directly instead.

New source `Digraph.compute_bitmaps`, `Digraph::Bitmaps`, its constant and six
instance methods (plus relation/values readers) form a distinct indexed, incremental, in-place Integer-bitmap
API. They have no accepted native public equivalent in this phase and remain
unqualified in the rehearsal. The nine discovery rows stay missing pending
separate complete API/lifecycle/domain assessment; this intake is not a completed
absence or divergence decision. A generic `compute` result is not evidence that
`add`, `solve`, `solved?`, their mutation/roots rules or their APIs are implemented.
The generic class/namespace partial rows remain partial. Source Bison 3.8+
compatibility remains pending on host Bison 2.3 as previously recorded.

The existing rehearsal and bounded receipts are preserved. All prior contracts
have current reverification for these inputs and require fresh proof after future changes. Canonical migration,
full source/native assessment and forward merges remain gated; E2 stays paused.

## Real rehearsal evidence and next assessment

[Commands](policy/commands.json), [template](policy/template.json),
[effective configuration](policy/config.json) and [actual exported row excerpts](policy/reviewed-export-rows.json)
record real revision-checked updates, verification, dry-run completion, completion
and export in the existing isolated rehearsal. The four generic method contracts
have current source/native proofs: [initialize](policy/verify-9.json),
[traverse](policy/verify-10.json), [compute](policy/verify-11.json) and
[private component closure](policy/verify-12.json). Each source/native pair
collects/executes/passes all 12,778 observations without skipped cases. The nine
prior bounded contracts are reverified and completed after shared input changes.
The generic class remains partial with reviewed notes/references; the namespace
is unchanged. The [nine indexed API rows](policy/indexed-api-pending-rows.json)
retain their actual missing statuses and are not certified by this checkpoint.

[Audit](policy/audit.json) passes 4,052 rows with 35 known source test-provider
reports (structural warnings, not behavioral passes). Real exported statuses are
240 ported, 1,357 partial, 233 intentional divergences, 41 skipped and 2,181 missing.
Only the newly qualified private generic closure moves from missing to ported.
[Stale review](policy/stale.json) has 13 current bounded policies, eight certified
original claims and 326 pending. Canonical vendor/export, prior stores/receipts
and stash remain separate. [Active assessment](../../handoff/vendor/ASSESSMENT.md).
