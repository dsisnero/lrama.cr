# Locationless synthetic tag contracts (queued)

The type-registry phase retained two complete boundary snapshots: source action
reference tags carry nil locations, while native tags carry the containing action
location. Source Tag construction also permits omission of location; native Base
currently requires it. Preserve the raw evidence in the completed type phase.

Start with Red tests for a locationless Tag constructor and nil explicit-reference
tag location, then inspect source Base/Tag/UserCode and every affected native
consumer before changing representation. Preserve actual parser token sites,
member extraction, equality, reference indexing/translation and located diagnostics.
Do not satisfy nil provenance by inventing a source location or dropping fields.

Exit: complete paired synthetic and located tag observations, exact error behavior
at supported boundaries, tagged parameterized/inline/midrule lowering, generated
execution in both frontend/generated lexer modes, and all affected shared gates.
Refresh scoped ledger evidence and a concrete next phase; commit, rebase, push
and verify clean sync. Resolver selection re-audit remains deferred.
