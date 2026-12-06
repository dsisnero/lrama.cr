# IELR contribution paths and compatibility — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Continue actual implementation with the existing native engine and upstream tests.
[Transition/cache work](ielr-state-transitions.md) and [conflicts](state-conflicts.md)
are complete at their documented boundaries; do not repeat those audits.

## Ordered implementation

1. Port `append_annotation_list` path identity: current source retains distinct
   matrices, instead of unioning incoming paths with the same origin/token/actions.
   Its tests cover stable order, duplicate suppression, nil/zero/nonzero
   contributions, shared indexes and separate receiving states. Preserve caller
   arrays and matrices.
2. Port containing-state kernel indexing and `dominant_contribution` semantics.
   An annotation's origin state may have a different kernel order; current source
   passes the containing kernels explicitly. Use the existing native Bitmap
   representation when adapting indexed contribution sets; do not revive packed
   bitmap storage or create a parallel state engine.
3. Port predecessor propagation, including contributions from enclosing kernels
   outside a transition lane, and source compatibility caching/shortcuts. Native
   `compatible?` is the current entrypoint; adapt it deliberately rather than
   adding a second independent implementation. Native Item value representation
   and identity-sensitive boundaries need explicit notes where they differ.
4. Keep all 14 transition/graph and 42 conflict observations, final-IELR CLI gating,
   and existing grammar/state specs green. Run required gates, update inventory
   and main handoff, and commit the complete feature before starting another.

Then port remaining predecessor-origin/dependency work and state/reporting changes
in the upgrade order. Runtime speed and correctness take priority over memory;
source/dependency pins and regex inventory vocabulary stay unchanged.
