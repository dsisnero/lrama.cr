# U0 unit-table parity and native runtime preservation

Candidate base `1a63563`; frozen source
`15a5a018d11f59d04503b7591ce716d35f2bb565`; ordinary vendor/ledger pin remains
`6e5d75d9679195e0973e87b7d0736da0dfb6549c`. This completes the explicit unit-rule
policy intake, not U0 migration or whole-port qualification. No ledger, export,
pin, status carry or forward merge is changed by this evidence.

## Contract and native policy

`Grammar#eliminate_unit_rules?` follows source Boolean semantics: absent is false;
a present nil/empty/true value is true; false is false; other values raise.
The common Boolean helper also repairs valueless keep-unreachable directives.
Source validates keep-unreachable during grammar validation; elimination is
consulted during Context construction, including with preservation requested.
Native preserves that timing and error text.

`TableBuilder.new(..., preserve_unit_rules: false)` defaults to the source policy.
When enabled, a destination can be bypassed only if it has exactly one reduction,
that rule is a non-initial one-symbol rule without an explicit action, and the
state has no terminal or nonterminal transitions. Shifts and gotos follow the
chain through the original source state's transition on each reduced LHS.
Explicit/empty actions and competing transitions remain barriers. Caching is by
state ID; the state graph is never redirected or pruned by this table operation.
Existing state/grammar numeric domains and mutable-input boundaries remain.

The raw getters expose those source-equivalent optimized tables and metadata.
**`to_tables` is the native runtime export, and preserves every reduction.**
It rebuilds a preservation-mode table when the raw builder is optimized.
Native implicit defaults can convert types and observe locations, hooks, CST and
recovery behavior; classification alone cannot justify dropping them. Source
`Interpreter` likewise reconstructs preserved tables for CST/trace, and source
error-reporting Command requests preservation. The native Runtime/Tables ABI is
unchanged; no C stack-replacement fast path or native speedup is claimed.
Manually constructing native runtime Tables from optimized raw getters is not
qualified by this intake. The canonical export is the supported preservation path.

## Red, Green and independent observations

[Fresh baseline](unit-baseline.json): root preflight/lint/default pass; root
inventory retains only the known store/export mismatch. Isolated candidate passes
inventory 1,982 with 17 known provider warnings. Crystal builds run sequentially
with the root absolute `.crystal-cache` and `TMPDIR=temp/vendor-update-logs/tmp`.

- `crystal spec spec/vendor_unit_rules_spec.cr` Red: five examples/three contract
  failures, zero errors/pending. Empty/true flags still entered states 1 and 6;
  invalid values were not rejected. Absent/false controls passed.
  [Log](unit-red.txt). No compiler/setup failure is counted as behavioral Red.
- Expanded Green: same command, nine examples/zero failures/errors/pending.
  [Log](unit-green.txt). Includes preservation, unchanged graph structure,
  preserved runtime export, invalid-with-preserve and valueless keep-unreachable.
- `make spec-vendor-unit-rules` compares 352 complete raw-table/metadata/native-export
  configurations against actual source Pipeline/Context: eleven grammars ×
  LALR/IELR × retained/pruned × original/reversed reduction order × enabled/disabled
  × preserve override. Source native-export controls use `preserve_unit_rules: true`.
  [Snapshots](table-snapshots.jsonl), [matching hashes](snapshot-hashes.json).
- All 164 complete native renders (82 existing cases × LALR/IELR) are identical
  with the optimization requested or disabled, per frontend. This includes default
  conversions, nominal values, parameter binding, locations and stdlib consumers.
- Forty actual source C parsers and 160 preserved native configurations compare
  real execution with unit flags disabled/enabled, both frontends and both lexer
  backends, including accepted inputs after rejected inputs. Explicit named-token
  lexer adapters qualify outcomes rather than table identity after renaming.
  [Generated log](unit-generated.txt). Execution has a 30-second timeout; bounded
  observations are not a proof of equivalence for all grammars or inputs.

The source implementation/tests in `context.rb`, `grammar.rb`, `interpreter.rb`,
`command.rb` and `spec/lrama/context_spec.rb` are normative. The optional DeepWiki
orientation lookup did not execute because automatic approval review hit a usage
limit; the checked-in source and actual source execution supplied verification.
No external lookup result was substituted for source evidence.

## Integration and remaining work

[Eighteen final gate commands](gates.json) pass; [summaries](gate-output.txt)
record lint 241, default/actual Logos 1,766 each, inventory 1,982 (17 known provider
warnings), build, table/analysis/report, parameters and CLI lifecycle. Runtime,
semantic/CST and full 82 source/164 C projection/328 native inline/stdlib consumers
run with `VENDOR_UNIT_RULES=true`; the native preservation policy matches their
unoptimized source C controls. Actual CLI checks prove disabled/enabled/bare code
identity, invalid rejection and four typed AST executions. All assertions remain.
The [228 source outcomes](execution-outcomes.json) include accepted-after-rejected
controls. Ruby 4.1.0 / Crystal 1.22.3 / LLVM 23.1.8 ran the checks. Initial harness
compile/name issues were corrected and are not counted as behavioral Red.

The optimization is implemented at the raw-table API; native execution deliberately
preserves reductions. This is an explicit native runtime policy to record during
real migration, not an automatic source completion or an unqualified optimization.
U0 next owns raw-string/chunk/reference lexer qualification, the full
418 changed/257 retired/2,327 added and 334 stale claim review, real Porting migration
and main acceptance before main → core → ergonomics integration. E2 remains paused.

## Ergonomics handoff refresh

Implementation and source/native qualification live only on isolated main-based
`chore/vendor-main-update` checkpoint `56b731ed7b0c8c2381dad1bf58326c46a68cbf80`. Commands/source paths above
refer to `temp/vendor-main-update`. This ergonomics commit mirrors documentation
and evidence only. Main/core/vendor pins, ledger export, shared root store and
original stash remain unchanged. Root gates are in `root-gates.json`; its known
store/export mismatch is preserved.

Root refresh: preflight, lint 283 and default 1,930 pass. Inventory retains only
the recorded `Store differs from committed export` failure; the shared store and
original stash are preserved. Candidate inventory passes all 1,982 rows.
