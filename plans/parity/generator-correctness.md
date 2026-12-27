# Generator correctness — complete area

The canonical current status and ordered queue are in
[the main parity plan](../parity.md#where-we-are). Update that block after every
phase; do not advance it merely because a seed passes.

Read [the small-context handoff](../../docs/handoff/generator/START_HERE.md), then
only the packet named by the first **Next up** item. Packets contain the failing
command, source evidence, integration scope, pitfalls and observable exit checks.
[The master design](../../docs/generator-correctness.md) provides supporting detail.

After Red/Green and full phase acceptance: run code gates, record accurate parity
boundaries and evidence, promote fixed deferred tests into normal gates, update
`plans/parity.md`, commit, pull/rebase, push and verify clean synchronization.

C1-C6 are complete at their recorded native scopes. [C6 acceptance](../../docs/receipts/product-qualification/README.md)
closes this branch's correctness queue; convenience work remains deferred.
