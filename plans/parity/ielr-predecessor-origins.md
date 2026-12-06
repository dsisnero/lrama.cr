# IELR predecessor origins and dependency construction — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Continue the existing state engine. [Annotation paths](ielr-annotation-paths.md),
[transitions](ielr-state-transitions.md) and [conflicts](state-conflicts.md) are
complete at their documented native boundaries; retain their evidence.

## Ordered implementation

1. Port source `item_origins` and its nearest upstream state specs. Use the
   explicit stack and a construction-scoped cache, retaining reverse predecessor
   order and duplicate suppression. Existing native `predecessor_dependencies`
   repeatedly walks predecessors without memoization.
2. Adapt `predecessor_dependencies`: require positive dot positions, reuse cached
   origins and deduplicate resulting gotos. Share origins across
   `compute_goto_internal_or_predecessor_dependencies` before splitting changes
   predecessor relationships. Preserve native value-Item boundaries explicitly.
3. Verify remaining native state caches/lifecycle against the pinned source where
   these consumers require it (transition enumeration after splitting and relation
   construction). Do not install a second state engine or change dependency pins.
4. Compare complete ordered dependency/origin observations and resulting IELR
   graphs with Ruby, retaining 26 annotation, 14 transition and 42 conflict
   comparisons. Run required gates, update inventory and the main handoff, then
   commit the feature before starting the remaining state/reporting work.

Native Set bitmap storage stays in place. Runtime speed and correctness take
priority over memory. Regex discovery vocabulary and deferred resolver re-audit
remain unchanged.
