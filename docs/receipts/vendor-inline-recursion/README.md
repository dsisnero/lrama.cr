# U0 inline recursion and start validation

Implementation is isolated on `chore/vendor-main-update`; source is frozen at
`15a5a018d11f59d04503b7591ce716d35f2bb565`. Canonical vendor/export remain at
`6e5d75d9679195e0973e87b7d0736da0dfb6549c`; U0 and migration remain open.

## Red, Green and behavior

[Fresh root/isolated preflight/lint/default/inventory baselines](baseline.json) match the accepted
checkpoint. Only root inventory has the preserved store/export mismatch. Crystal
builds remain serial with the root absolute `.crystal-cache` and
`TMPDIR=temp/vendor-update-logs/tmp`.

`crystal spec spec/vendor_inline_recursion_spec.cr` records
[one actual contract failure](red.txt), zero errors: the injected cycle loses the current-source definition site
and full cycle path. Its source observation is regenerated from the real frozen
checkout before testing. The [same assertion turns Green](green.txt). Initial compiler/helper
corrections are setup work, excluded from behavioral Red.

A dedicated native `Inline::Validator` mirrors the current traversal. Its ordered
visiting path supplies the exact error location and cycle chain. Cached used-
parameter sets track arguments only when the inline callee substitutes them;
caller parameters keep their scope, including applied parameter names. This
rejects direct, mutual, argument-exposed and growing inline cycles while accepting
discarded cyclic arguments and nested uses of the same rule. Definition order and
last applicable definition/arity remain source controlled. Expansion-time guards
preserve actual call sites for cycles visible only after higher-order substitution.

Source-named recursion/start error categories are retained. Explicit zero-parameter
inline start symbols are rejected at the start-symbol identifier. Standalone validator
`no_inline: true` skips recursion checks but still checks the start symbol, as in
source; this does not implement compiler-wide `--no-inline` or its rendering mode.
The existing 200-symbol growing-instantiation limit stays unchanged. Limit/budget
rejection is not proof that an arbitrary expansion is unreachable.

## Coverage and integration

The [normal/source corpus](observations.jsonl) has 125 complete observations, including 58 real CLI
workflows (LALR/IELR), repeated standalone validation under both flag values,
preparation, an injected registry with distinct donor/target paths, higher-order
and overloaded calls, used/discarded parameters, shadowing, direct/indirect/prefix
cycles, suffixes, multiline/CRLF, aliases/tags, ordinary recursion and nonrecursive
controls. Source error categories, complete messages/carets, lowered RHS data,
status/stdout and existing output/report replacement are compared exactly.

The original injected-cycle assertion remains exact; the two prior validation/
prepare assertions are upgraded to complete donor-site messages and category.
The named registry expectation adapter is removed; its current-source error now
matches directly. All other registry identity/mutation/cache, action/unit and
metadata assertions remain in place. Two additional native owned-input tests check
closure, exact errors and unchanged output/report files for cycle/start failures.
No diagnostic text is filtered to fit the source oracle.

## Acceptance and real Porting

All [30 sequential acceptance commands](gates.json) pass: lint 252, default/actual
Logos 2,312 each, the current-source/recursion/selection/warning frontends,
parameterized contracts/registry, diagnostics and reports, Type/Rule/code
projections, parameters/CLI lifecycle, generated runtime/typed values,
inline/stdlib/unit policy, canonical isolated inventory/build and token/mixed
warning integration. [Raw gate logs](gates/) retain the complete results.
Canonical isolated inventory remains 1,982 rows with 17 known provider warnings.

[Policy template](policy/template.json), [effective configuration](policy/config.json),
[real commands](policy/commands.json) and [exported evidence](policy/reviewed-export-rows.json)
record revision-checked reference updates, verification, dry-run/real completion,
export and audit in the isolated SQLite rehearsal. The existing six bounded
contracts are reverified against the changed global inputs. New
[inline validation verification](policy/verify-inline-validation.json) qualifies
only `Inline::Validator#validate!` in the supported model. Both source and native
checks collect/execute/pass all 125 complete observations. Wider integration is
established by the separate actual frontend and generated-runtime gates. Source
CLI bison templates are declared receipt inputs; Ruby runs explicitly as UTF-8.

The [audit](policy/audit.json) passes 4,052 rows with the same 35 source-provider
reports; those warnings are not executed behavioral tests. The real export has
238 ported, 1,358 partial, 233 intentional divergences, 41 skipped and 2,182 missing.
The [stale worklist](policy/stale.json) retains four certified claims and 330
pending. The new validator method is outside that original stale list; seven
bounded contracts do not establish whole-class or whole-port completion.
No exported status is hand-edited; canonical migration remains gated.

## Bounds and remaining work

Only the supported native model/coordinate/count domain is certified. Compiler-wide
no-inline, locationless start tokens, arbitrary subclass/post-prepare mutation and
unrestricted new source APIs remain outside scope. The model is static inline
validation plus the existing dynamic expansion guard; no parser-witness minimality
or unreachability claim follows from these tests. Container claims remain partial.

Implementation, tests, real rehearsal evidence and refreshed plans are reviewed,
committed, rebased and pushed together; root mirrors documentation only.
The next packet is [type declaration registry](../../handoff/vendor/TYPE_DECLARATIONS.md).
Main/core/vendor/export and the root shared store/stash remain preserved.

## Ergonomics handoff refresh

Implementation and real rehearsal receipts live on isolated main-based
`chore/vendor-main-update` checkpoint `04fecb963987baa3f36dd00a0d8dae6e60a539e1`. Commands and source paths
above refer to `temp/vendor-main-update`. This branch mirrors documentation/evidence
only. [Root gates](root-gates.json) retain the known shared-store/export mismatch;
root preflight/lint/default pass. Main/core/vendor pins, canonical export, root store
and original stash remain preserved.
