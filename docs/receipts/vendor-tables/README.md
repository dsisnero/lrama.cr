# U0 Context metadata and table/runtime qualification

This intake is on isolated main-based `chore/vendor-main-update`, based on
`8581174`, against frozen source `15a5a018d11f59d04503b7591ce716d35f2bb565`.
Ordinary vendor/ledger pin remains `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
U0 remains active; this is not a vendor migration or whole-port completion.
No ledger/export/pin change, identity mapping, completion carry or forward merge
is made here. The root shared store and original stash are preserved.

## Source review and scope

Source `lib/lrama/context.rb` and `spec/lrama/context_spec.rb` are normative.
The adapted production/tag/action grammar in
`spec/fixtures/vendor/tables/metadata.y` comes from the source's unit-rule context
spec. `scripts/audit/vendor_tables.rb SOURCE --metadata FILE` regenerates its
six-array fixture with a source pin guard. DeepWiki was consulted for orientation;
its indexed account omits newer unreachable-state and unit-elimination behavior,
so the frozen implementation/tests and actual observations govern this intake.

Six Context metadata arrays are now available on native `TableBuilder`:
`yyrbase`/`yyrgoto` map action numbers to reduction goto bases/defaults;
`yydlen`/`yydbase`/`yydgoto` map states through their default action number;
`yyunit` classifies one-symbol rules without explicit actions, excluding the
initial rule. The dummy rule at index zero supplies zero values for error/default
sentinels. The first five arrays memoize per instance; `yyunit` returns a fresh
array like source. Explicit empty actions remain action barriers.

These are TableBuilder API additions. The native `Generator::Crystal::Tables`
and `Runtime::Parser` interfaces, generated layouts and reduction execution are
unchanged. Native rule/state/array numeric domains remain Int32; arbitrary Ruby
integer domains, arbitrary array mutation and unprepared/malformed state/table
objects are not certified.
No source Context completion claim is carried into the ledger by this receipt.

## Red, Green and complete table comparison

Fresh root/candidate preflight, lint, default and inventory are recorded in
[baseline gates](table-baseline.json). Root's known store/export mismatch remains;
the isolated candidate passes inventory 1,982 with 17 known provider warnings.
Crystal builds are serial, using the root absolute `.crystal-cache` and
`TMPDIR=temp/vendor-update-logs/tmp`.

- Initial comparison: all 80 original complete raw layouts and decoded matrices
  already match. [Result](table-initial-comparison.json). No packing behavior was
  changed to manufacture a Red or match an unobserved difference.
- API Red: `crystal spec spec/vendor_tables_spec.cr`, six examples/six missing
  API contract failures after successful compilation, zero errors/pending.
  [Log](table-metadata-red.txt). API existence assertions precede conditional
  calls, so a missing method fails the contract without a compiler/setup failure.
- Expanded Green: same command, nine examples/zero failures/errors/pending.
  [Log](table-metadata-expanded-green.txt). Exact source metadata, per-method
  identity, independent builder caches, rule/default indexing, zero sentinels
  and explicit empty-action classification are normal maintained specs.
- `make spec-vendor-tables` compares all terminal and nonterminal fallback matrix
  entries, full raw arrays and all six metadata arrays for ten grammars ×
  LALR/IELR × retained/pruned graphs × original/reversed reduction ordering.
  Source uses the actual Pipeline and Context; native uses the actual frontend,
  state computation and TableBuilder. The corpora include reduce/reduce order,
  selected shifts/reductions, empty/default rules, nonassoc errors and both
  omitted-state regressions. Comparisons do not discard non-edge GOTO fallbacks.
- Real source C/native execution uses explicit named-token lexer adapters;
  the empty grammar gets an unused terminal to represent invalid nonempty input.
  Those adapted executions compare outcomes, not raw identity after token
  renaming. The original grammars are used for exact table comparisons.
  All 80 source C/320 native configurations pass. The corpus has 456 source
  outcomes (236 accepts/220 rejects), matched by each frontend/backend set.
  [Generated log](table-generated.txt), [full snapshots](table-snapshots.jsonl),
  [matching hashes](snapshot-hashes.json), [outcomes](execution-outcomes.json).
  A single native parser is reused over each case's valid/invalid sentences,
  then repeats its accepted control after failures. All 80 source controls check
  both statuses and end in acceptance; all four native execution sets match.
  Runners time out after 30 seconds. Bounded sentences do not prove language
  equivalence for all grammars or inputs.

## Packing review

Source reduction entries use ascending rule priority and claimed shift/error
bits; native applies earlier rules last, then overlays selected shifts and
nonassoc errors. GOTO defaults select the most frequent destination, first
encountered on a tie. Both sort vectors by descending width/count and retain
insertion order on ties. Both reuse identical vectors and choose the first free
base not already used by another vector, starting at the low free slot minus
the first key. Source now accelerates that search with bit windows/runs; native
retains its scalar array scan. The 80 complete representations match, including
zero/negative bases and sentinels; no universal performance or equivalence proof
is claimed from this corpus. SharedClosure row storage and bit-window helpers
remain source implementation details, not newly ported native APIs.

## Explicit unit-rule boundary and remaining U0 work

[Five actual source controls](table-unit-source-boundary.jsonl), collected by
`scripts/audit/vendor_unit_boundary.rb SOURCE`, show that absent/false flags keep
states 1 and 6, empty/true `lr.eliminate-unit-rules` removes them from table
transition destinations, and explicit `preserve_unit_rules: true` keeps them.
Invalid values raise when Context consults the Boolean. Classification arrays
stay the same across these policies.

Native tables retain every unit reduction. The new `yyunit` is classification,
not an implementation of the opt-in elimination or preserve keyword. Existing
unknown `%define` storage behavior is unchanged; the optimization flag currently
has no native table-optimization effect. This source-only capability must be
classified honestly during reviewed migration, not marked ported by metadata
or accepted/rejected sentence equality. Source Interpreter preserves reductions
for CST/trace; native implicit defaults can additionally convert types and invoke
location/hook/recovery behavior. Skipping those reductions needs its own runtime
policy and source-backed acceptance, captured in
[the queued capability packet](../../handoff/vendor/UNIT_RULES.md).

[Seventeen final gate commands](gates.json) pass; [summaries](gate-output.txt)
record lint 240, default/actual Logos 1,757 each, inventory 1,982 with the known
17 provider warnings, build, historical table/analysis/report, runtime, parameter,
typed-value/CLI and full 82 source/164 C projection/328 native inline/stdlib checks.
The final generated rerun adds explicit accepted-after-rejected parser reuse.
Nine new specs are normal gates; `make spec-vendor-tables` is maintained required
U0 generated acceptance. Ruby 4.1.0 / Crystal 1.22.3 / LLVM 23.1.8 ran the checks.
New document links, all snapshot dimensions, source controls and plan budget
were validated; no assertion was removed to obtain Green.
 U0 still requires
remaining lexer contracts, full 418 changed/257 retired/2,327 added and 334 stale
claim review, real Porting migration and main acceptance before main → core →
ergonomics integration. E2 stays paused.

## Ergonomics handoff refresh

Implementation and source/native acceptance live only on isolated main-based
`chore/vendor-main-update` checkpoint `1a63563d4df6c41818fcc8ba98ef2f2618f1d294`. Commands and source paths
above refer to `temp/vendor-main-update`. This ergonomics change mirrors only
documentation/evidence. Main/core/vendor pins, the shared root ledger and original
stash remain unchanged. Root documentation gates are in `root-gates.json`; the
known root store/export mismatch is preserved.

Root refresh: preflight, lint 283 and default 1,930 pass. Inventory reproduces
only the recorded `Store differs from committed export` failure; the root store
is preserved. Candidate inventory passes all 1,982 rows.
