# State-analysis delta closeout — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Previous: [completed LALR read/follow propagation](lalr-read-follow-sets.md).

## Scope

Perform a bounded closeout of the changed state-analysis surfaces at this pin,
using the completed evidence already indexed in the main plan. This is not a
request to audit every missing ledger row or infer whole-class parity from graph
fixtures. Resolve remaining changed-contract gaps before moving to runtime/codegen
and CLI/reporting. Resolver re-audit remains deferred.

## Ordered next work

1. Run the AGENTS.md resume gates. Read the relevant state-analysis portions of
   the [upgrade delta](upstream-upgrade.md#ordered-subsequent-areas) and current
   ledger; open completed evidence only as needed to substantiate a decision.
2. Compare changed source surfaces against the previous pin, including Bitmap,
   Digraph, States, State and Item. The source diff can be inspected with:

   ```bash
   git -C lrama diff b5eba1e35c19ad0911b486fe31acf16f4217b7da..6e5d75d9679195e0973e87b7d0736da0dfb6549c -- lib/lrama/bitmap.rb lib/lrama/digraph.rb lib/lrama/states.rb lib/lrama/state.rb lib/lrama/state
   ```

3. Build a compact changed-contract/evidence table, distinguishing completed
   source behavior, documented native replacements and genuinely remaining gaps.
   Confirm shared Item pooling/value semantics, complete membership booleans,
   relation/cache lifecycle, conflict/default-reduction behavior and split versus
   unsplit reconstruction claims from current evidence. Do not repeat established
   experiments or reopen deferred resolver work.
4. Correct stale ledger notes only with the linked evidence. For example, Item
   pooling is now a documented native value boundary, and predecessor origins
   have a completed cache/traversal audit. Retain partial status wherever numeric,
   identity, mutable collection or malformed-graph boundaries remain unaudited.
5. If a real changed-contract gap remains, add a concrete scoped red test and
   finish it with required gates. Otherwise close the changed state-analysis area
   at its explicit boundaries and name the next concrete runtime/codegen or
   CLI/reporting feature after inspecting the native implementation and delta.
6. Refresh plans and actual per-symbol evidence, run the required checks for the
   final change, commit, pull with rebase, push and verify status.

Leave reference/dependency pins, Set storage, regex discovery vocabulary and the
current state engine unchanged unless a demonstrated behavioral gap requires a
scoped fix. No runtime/memory claim without measurement.
