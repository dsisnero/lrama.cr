# U0 Binding broad declaration review

Status: boundary assessment complete; all three broad claims remain pending.
Work stays on `chore/vendor-main-update`; ergonomics mirrors documentation only.
Frozen source is `15a5a018d11f59d04503b7591ce716d35f2bb565`; canonical vendor and
seed remain `6e5d75d9679195e0973e87b7d0736da0dfb6549c`. No migration or branch
merge follows from this assessment. E2 remains paused.

## What these rows mean

The real discovery snapshots identify three distinct file/owner occurrences:

| Exact suffix in `lib/lrama/grammar/binding.rb` | Source/native mapping | Assessment |
| --- | --- | --- |
| `namespace::Lrama` | Outer `module Lrama`, reopened in other files | Declaration nesting matches; this file does not prove all Lrama behavior |
| `type::Lrama::Grammar` | Reopened `class Grammar` enclosing Binding | Declaration nesting matches; this file does not prove the complete Grammar class |
| `type::Lrama::Grammar::Binding` | Binding class containing the ten reviewed source methods | Bounded method behavior matches; unrestricted class/API equivalence remains unqualified |

[Exact discovery excerpts](discovery-excerpts.json) retain the engine's old/new
content fingerprints and full snapshot hashes. These are real Porting discovery
records, not a substitute parser or newly assigned statuses. The nested class
bodies changed while declaration names/kinds remained stable. No Ruby callable
signatures are available in these snapshots. A content fingerprint detects drift;
it does not establish behavioral equivalence or make the enclosing namespace a
whole-project API assessment.

## Executed API boundaries

The unchanged [ten method projections](../vendor-binding/README.md) retain 183
complete paired observations and their integrated parser-consumer qualification.
They use an actual resolver. Separate probes establish why the broad claims
cannot be completed from a declaration-presence check:

- [Ruby output](source-boundaries.json) reports Module/Class/Class nesting,
  three required constructor parameters, two public and eight private methods.
  Calling `Binding.new([], [])` raises the exact recorded `ArgumentError`.
- [Native output](native-boundaries.json) accepts the two-argument constructor,
  reports legacy `source_semantics? == false`, and reports true with a resolver.
  The extra query and optional resolver are retained native APIs.
- Ruby `send(:build_param_to_arg, [], [])` executes the private helper. The
  [native diagnostic](native-reflection.txt) rejects the typed equivalent because
  `Binding#send` does not exist. Several source helpers are inlined rather than
  exposed as separately callable native methods.

These are explicit language/API boundaries, not a supported-behavior regression
or a Red/Green repair. No production, fixture, test or verification-profile code
changes in this phase. The temporary probe programs are archived under [probes](probes/).
To reproduce, copy them into the isolated checkout's `temp/binding-scope/probes/`,
run `ruby temp/binding-scope/probes/source.rb "$VENDOR_INTAKE_SOURCE"`, then run
the native program with `crystal run temp/binding-scope/probes/native.cr`.
Build `native-reflection.cr` separately and require exit 1 plus the recorded
undefined-`send` diagnostic. Use the documented cache/TMPDIR environment and run
Crystal commands sequentially. Unknown Ruby token/hash/subclass/reflection,
unbounded coordinate/numeric domains and arbitrary custom mutations remain outside
the method-level evidence.

## Reviewed decision and continuation

Retain all three historical imported `ported` markers without new completion
policies; their real stale states remain pending. The notes explicitly record
the restricted evidence and unresolved broad scope. Ordinary `update` cannot
downgrade these claims. Full reviewed migration classification must resolve them;
neither resetting the store nor weakening the claim to declaration presence is
acceptable. No `verify`/`complete` is requested for these unqualified broad rows.

[Revision-checked commands](policy/commands.json), [exported row excerpts](policy/reviewed-export-rows.json),
[audit](policy/audit.json) and [stale review](policy/stale.json) preserve the actual
result: 23 existing bounded policies current, eleven original claims certified,
323 pending. All three reviewed broad rows remain visible at the front of the
stale list. Reviewed unresolved is not certified; no pending count is reduced.

The next **unreviewed** priority-0 behavior is
[`InstantiateRule#initialize`](next-unreviewed-stale-row.json), followed by Symbol
construction and their enclosing declaration claims. Assess constructor metadata,
argument-array identity, size/expression snapshots and generated consumers against
the actual frozen source. A real supported mismatch needs focused Red/Green;
boundary-only assessment must not manufacture one. [Active packet](../../handoff/vendor/ASSESSMENT.md).

## Applicable acceptance

The [eight fresh baseline commands](baseline.json) pass in both checkouts:
preflight, lint, default specs and canonical inventory. Root remains lint 283 /
1,930 examples; isolated remains lint 260 / 2,802 examples; both canonical
inventories pass 1,982 rows with 17 known warnings. [Four final checks](gates.json)
also pass: the two existing focused Binding examples, 183 complete source/native
observations in default and actual Logos, then isolated/root canonical inventory.
These documentation-only edits leave production/tests/profile inputs unchanged;
the prior sixteen integrated/generated-consumer gates retain their recorded scope.
No additional class completion is claimed.

Full inventory envelopes remain in ignored assessment scratch; committed evidence
retains revision-checked update receipts and the three-row real export excerpt.

Isolated assessment commit: `93bdd9f5ab8b731d331937f0842d14d6a148f6fe`; ergonomics mirrors documentation only.
