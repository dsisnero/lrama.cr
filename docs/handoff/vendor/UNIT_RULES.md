# U0 unit-rule table/runtime policy — accepted scope; U0 remains active

Frozen source `15a5a018`; candidate base `1a63563`; ordinary pin `6e5d75d`.
[Red/Green, policy and source/native evidence](../../receipts/vendor-unit-rules/README.md).

Implemented: source Boolean semantics and timing, opt-in raw shift/GOTO redirects,
explicit `preserve_unit_rules` constructor override, action/competing-transition
barriers and unit-chain following without changing the state graph.
Native `to_tables` deliberately exports preserved tables, like source Interpreter,
so implicit conversions, CST, locations, hooks and recovery observe all reductions.
The source C stack-replacement fast path is not a native runtime feature or speedup.

Five initial examples produced three contract failures. Nine normal examples now
pass. All 352 raw-table/metadata/runtime-export configurations match source per
frontend. All 164 complete native renders are identical across requested/disabled
flags; 40 source C/160 native parser configurations pass with parser reuse.
Flag-enabled native runtime/typed/stdlib and actual CLI consumers qualify the
preservation policy. Bounded cases do not prove universal grammar equivalence.
No ledger/export/pin update or forward merge is made by this intake.

Next: [raw-string/chunk and reference capture](LEXER.md), then full 418 changed /
257 retired / 2,327 added and 334 stale claim review, real Porting migration and
main qualification before main → core → ergonomics. E2 stays paused; preserve
root shared store and original stash. Record native preservation explicitly in
migration rather than carrying a source optimized-runtime completion claim.
