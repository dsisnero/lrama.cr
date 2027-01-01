# U0 located parameterized-rule errors qualification

Implementation is isolated on `chore/vendor-main-update`. Source is frozen at
`15a5a018d11f59d04503b7591ce716d35f2bb565`; canonical vendor/export stay at
`6e5d75d9679195e0973e87b7d0736da0dfb6549c`. U0/full migration remain open.

The earlier receipts are refreshed by [inline validation](../vendor-inline-recursion/README.md), which records current rehearsal counts.

## Behavior and source evidence

Fresh root and isolated preflight/lint/default/inventory baselines match the
recorded state: only root inventory has its preserved store/export mismatch.
All Crystal builds run serially with the root absolute `.crystal-cache` and
`TMPDIR=temp/vendor-update-logs/tmp`. Source and reference submodules stay clean.

`crystal spec spec/vendor_parameter_errors_spec.cr` first establishes two failures,
zero errors: exact current-source missing-rule/arity diagnostics lack locations
and expected/given counts. The source oracle is independently regenerated from
the actual frozen checkout. After selection-message changes, both tests still
fail for identifier-only carets. The parser then migrates ordinary unsuffixed
call nodes to the complete call extent; both original regressions turn Green.
Initial missing-require/test-helper setup corrections are not behavioral Red.

The native selector matches current source: consider only named definitions with
parameters, exclude inline definitions from ordinary matches, preserve last matching
ordinary definition, and report sorted distinct accepted arities. Inline-only names
still contribute to arity diagnostics. Zero-argument direct API calls and zero-
parameter definitions are distinguished from unsupported ordinary grammar syntax.
Nested and suffixed nodes retain their actual parser/binding locations.

The expanded corpus has 86 complete paired observations: 74 real CLI workflows
(37 scenarios × LALR/IELR) and twelve direct resolver calls, with valid controls.
Each CLI record checks status, stdout, complete stderr and existing output/report
replacement. Cases cover direct/nested/suffix calls, definition-site errors,
inline/ordinary overloads, aliases/tags, multiline/CRLF, repeated arguments,
higher-order bindings and zero counts. Four further normal tests retain the original
two exact CLI regressions and check owned-input closure/file preservation for both.
No native diagnostic is filtered or normalized to fit the oracle.

## Source-version integration and bounds

The two old-pin missing-rule/arity adapters in the diagnostics gate are removed;
all 34 real CLI observations now match actual frozen-source output directly.
The parameterized contract and registry gates retain complete old constructor,
setter, sharing, cache, action and unit-reduction controls. Only lowered call-site
locations and selection-error observations migrate to actual current source.
Raw current records are independently regenerated and retained: nine parsed
contract records and ten registry outcome records. The Type and code-projection
consumers also query actual current-source sites independently, verify rule
identities/counts, and migrate only their exact location fields; type, tag,
action, reference, renderer and state data stay fully asserted. Current-source removal of RHS
setters and native action/unit differences are explicit existing boundaries;
the observers do not invent replacement source APIs or weaken those assertions.

The registry's named `injected-cycle` error stays pinned to the exact old rejection.
Its current-source located cycle-path diagnostic is a separate contract, queued in
[the next packet](../../handoff/vendor/RECURSION_ERRORS.md). No recursion behavior
or instance-size budget changes here. Native coordinate/count widths, unsupported
vendor APIs and full container claims remain partial. Wider Ruby numeric domains
and arbitrary subclass/post-prepare mutation are not certified by this component.

## Acceptance and Porting

All [29 sequential acceptance commands](gates.json) pass: lint 249, default/actual
Logos 2,184 each, both current source/native error frontends, parameterized
contract/registry, warning/diagnostic/report, Type/Rule/code projection, parameter/
CLI lifecycle, runtime/typed values, inline/stdlib/unit policy, isolated inventory
and build, and token/mixed-warning integration. Existing generated parser and
native boundary assertions stay intact. Canonical inventory remains 1,982 rows
with 17 known provider-report warnings.

[Policies](policy/template.json), [effective configuration](policy/config.json),
[real commands](policy/commands.json), [exported row evidence](policy/reviewed-export-rows.json).
The existing five contracts are reverified against the changed global
source/target/profile inputs. The new [selection verification](policy/verify-selection.json)
and its dry-run/real completion receipts qualify only
`Parameterized::Resolver#select_rules` in the supported domain. Source and native
checks each collect/execute/pass all 86 observations; separate real frontend gates
and full suites provide the wider integration evidence. Source bison templates
are declared inputs because this collector runs the real source CLI. Ruby parent
and child processes explicitly use UTF-8 in sanitized verification environments.

Real Porting performs revision-checked reference updates, verification, completion,
export and audit only in the isolated rehearsal. No exported statuses are hand-edited.
The [audit](policy/audit.json) passes 4,052 rows with the same 35 source provider-report
warnings, which are not executed behavioral tests. The real export contains 237
ported, 1,358 partial, 233 intentional divergences, 41 skipped and 2,183 missing.
The [stale worklist](policy/stale.json) has four certified claims and 330 pending;
two additional newly qualified methods are outside that stale list. Full container
claims are not automatically renewed.

Canonical migration, main/core/vendor pins, root shared store and original stash
stay preserved. The next packet is located inline-recursion diagnostics; U0 and
forward merges remain open. Implementation/evidence and the documentation handoff
are committed, rebased, pushed and checked for clean synchronization before ending.

## Ergonomics handoff refresh

Implementation and real rehearsal receipts live on isolated main-based
`chore/vendor-main-update` checkpoint `0d0bf4f4618de22d5808845fb1a956822078eacd`. Commands and source paths
above refer to `temp/vendor-main-update`. This branch mirrors documentation/evidence
only. [Root gates](root-gates.json) retain the known shared-store/export mismatch;
root preflight/lint/default pass. Main/core/vendor pins, canonical export, root store
and original stash remain preserved.

The [post-commit check](policy/stale-postcommit.json) retains four certified
stale claims and 330 pending after implementation commit and push.
