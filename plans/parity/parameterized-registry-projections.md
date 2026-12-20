# Programmatic parameterized registry edits (complete)

Completed 2026-12-20 against `ruby/lrama v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Reference/dependency pins and
lookup priorities stay unchanged. The deferred symbol lookup/validation re-audit
is not reopened; the source inline-cycle guard is part of this registry lifecycle.

## Red → Green

```bash
CRYSTAL_CACHE_DIR="$PWD/.crystal-cache" crystal spec spec/parameterized_registry_spec.cr
```

All first five specs failed before implementation: replacement arrays were not
visible from the root; helper return/array identity diverged; prepend/empty/aliased
prefix handling retained detached arrays; stored-resolver delegation was stale.
Removing duplicate root storage makes the same five tests pass.

Source review also found its private inline-cycle validation before expansion was
absent natively. A bounded spec-only probe produced the missing-method Red without
running an unbounded expansion. Porting the guard and invoking it before expansion
makes the sixth spec pass, including real prepare rejecting an injected cycle.
[Archived logs](../receipts/parameterized-registry/README.md) retain both Reds and
final Green. The probe is test-only; no new public validation API is introduced.

## Canonical view and lifecycle

The root getter reads the stored resolver's current array. Root append delegates
to that resolver and returns the same array; prepend assigns/returns one fresh
concatenation, preserving prefix/original arrays and rule identities. Empty prefixes
still copy; a prefix aliased to the current registry safely duplicates entries.
Root helpers use the stored resolver even under a public-reader override, as source
does. Registry replacement, direct appends and clears are visible through both views.

Definition edits are supported before prepare, including library-style prepending
and ordinary/inline injection. Existing last-definition selection is preserved.
The source cycle guard validates current inline definitions before expansion,
including parameter-name shadowing. Its visiting/visited hashes track rule objects,
using existing find_inline behavior; selection and reference scanning are unchanged.

Registry edits do not silently clear created-LHS IDs or rebuild normalized rules.
Post-prepare mutation updates the registry view while existing lowered rules/cache
objects retain their values and identities, matching source. These observations do
not promise repeated prepare or automatic invalidation of compiled artifacts.

## Paired and generated acceptance

`make spec-parameterized-registry` compares 21 complete scoped observations per
frontend against [the source oracle](../../spec/fixtures/parameterized_registry/oracle.jsonl),
using independent [Ruby](../../scripts/audit/parameterized_registry.rb) and
[Crystal](../../scripts/audit/parameterized_registry.cr) collectors. They retain
full rule/RHS/token/span/action/tag/arity/display data, mutation/helper returns and
identity, prefix/original arrays, cache values/identity, and complete lowered
ID/location/line/code/reference/precedence data or exact error messages.

Twelve direct cases cover array operations, cache retention and stored-resolver
delegation. Eight preparation cases cover replacement, append, prepending/shadowing,
clearing unused definitions, an injected inline cycle and parameter shadowing.
The final case observes registry/cache/lowered state after prepare without rerunning
preparation. Native compiled probes have a 30-second execution guard to bound cycle
regressions; receipt process checks also have their declared timeout.

The same gate compiles four frontend/generated-lexer programs. Each executes three
programmatic scenarios: replacement yields 14, appended Unicode inline code yields
14, and a prepended library definition preserves the existing user override yielding
5. Twelve native parses match complete stdout from three source C parsers. Language
fixtures retain native casts/hash comments/interpolation versus source C syntax;
whole generated program text is not equated.

[The workflow](../registry-workflow.json) captures source library/templates, native
and dependency code, collectors, specs, fixtures and configuration. Its
[verification/completion records](../receipts/parameterized-registry/README.md)
cover 21 executed direct observations each. Generated execution is separate,
excluded from those counts. Only the typed root current-registry getter has a new
exact completion claim; helper/validation/broader Grammar domains remain partial.

Shared gates pass: lint 199 files; default and Logos suites 1,388 examples each;
Logos generated lexer, build, Alys, inventory and real reconciliation/worklist.
All 196 unchanged source Parser/Grammar examples pass. Existing lowering/action,
quote/comment and declaration oracles pass; runtime execution passes 192 native
parses across eight programs with six complete source C trace comparisons.
A parallel shared ECR macro-cache compile lost an object file; the complete new
gate was rerun successfully with a dedicated cache, without changing assertions:

```bash
CRYSTAL_CACHE_DIR="$PWD/.crystal-cache/registry-paired" make spec-parameterized-registry
```

That tooling failure is not contract Red evidence. Nine ledger rows were reviewed:
one getter completion and eight partial helper/validation/Grammar rows. The source
check used isolated Git config, mise Ruby, `RUBYLIB=lib:spec` and
`rspec spec/lrama/parser_spec.rb spec/lrama/grammar_spec.rb` from `lrama/`.

## Native bounds and handoff

Native arrays require Parameterized::Rule elements, typed tokens/RHS fields and
Bool/String/Int32 domains; Ruby supports broader dynamic objects and integers.
Ruby Parameterized is a class; native Parameterized is a module. Existing reflection,
freezing, mutable String, synthetic-tag and C/native runtime boundaries stand.
The source's recursive validation strategy is preserved; no new large-depth or
whole-resolver performance/behavior guarantee is claimed. [Migration](../../docs/migration.md#programmatic-parameterized-registries).

Next: [feature-flag views](grammar-feature-flags.md), starting with the source bare
Boolean readers while preserving native predicate aliases and testing directive,
location-inference, CLI and generated consumers.
