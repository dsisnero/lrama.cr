# Sparse rule construction and query evidence

Reference: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

## Red and Green contracts

`crystal spec spec/sparse_rules_spec.cr` initially recorded three assertion
failures: omitted `_rhs` and `rhs` returned [] instead of nil, and a sparse rule
incorrectly equaled an explicitly empty production ([Red](red-defaults.txt)).
The source constructor returns nil and keeps that equality distinction.

Nullable public fields now preserve omitted/explicit nil, supplied-array identity,
mutation through aliases and nil replacement. Native `_rhs!`/`rhs!` enforce required
array context for lowering and prepared consumers, without manufacturing arrays.
The RuleBuilder missing-to-empty fallback is removed. Literal, LHS-location and
explicitly tagged/positioned sparse action projections retain lazy context access.

Review found direct ivar reads in the new checked helpers bypassed overridden
public RHS getters. A ninth regression records the intended error
([projection Red](red-projected-readers.txt)); the
[source probe](source-projected-readers.json) confirms empty/identity behavior.
Guards now call the public readers, preserving derived projections.

The old native default-array extension is retired. Existing array-independence
and diagram tests now supply explicit empty arrays for their empty productions;
all their assertions remain. Prepared consumers and audit/test helpers use checked
readers wherever arrays are required. No assertions are dropped to claim parity.

## Paired observations and boundaries

`make spec-sparse-rules` compares 51 complete shared records across the source and
both frontends: nine nullable/empty/nonempty constructor combinations, sparse
queries and equality, assignment/mutation/replacement, twelve lazy action cases,
and normalized/resolved/prepared metadata for ordinary, empty, midrule,
parameterized and inline grammars. Ten full LALR/IELR graphs include kernels,
closure, transitions, reductions/lookaheads and default reductions.

Sixteen complete invalid-query/action records are checked independently for each
backend. Ruby raises NoMethodError; Crystal raises explicit missing-context errors.
Native unresolved-LHS display fallback, hash behavior, typed value domains and
collection freezing remain explicit limitations. These differences are retained
as full boundary records, not erased into a common success/failure marker.

The fixture sources/oracles live in `spec/fixtures/sparse_rules/`; source private
normalization/resolution stages are invoked with send for characterization, not
claimed as public native/Ruby API identity. Source/native collectors each verify
all 67 records before reporting passed counts. Generated-runtime execution is
qualified separately by the consumer/runtime/AST integration gates.

[Focused Green](green-api.txt) passes 41 Rule specs; both full suites pass 1,579
examples. [Gate results](gates.json) retain exact commands and log hashes.
[Generated execution outputs](generated-execution.json) preserve complete source
and native payloads for rule projections, builder/normalized registries, runtime
traces and typed AST/actual CLI execution. [Verification](verify.json),
[fresh check](check.json), [configuration](effective-config.json) and
[reconciliation](reconciliation.json) keep their structural/runtime scopes explicit.

## Ledger scope and reproduction

Four reviewed decisions remain partial: Rule initialization, Rule class, equality
and empty-rule query. Equality changes missing to partial; no ported transition is
applied. Revision 195, fresh verify/check, effective configuration, reconciliation
and gate hashes are archived alongside this guide. Ruby discovery remains
source-only; the seventeen baseline provider warnings do not certify behavior.

Reproduce `make spec-sparse-rules`, `make spec-rule-code-projections`,
`make spec-rule-builders spec-normalized-rules`, `make spec-runtime-execution`,
`make spec-semantic-values`, and the standard lint/test/Logos/build/Alys/inventory
gates. For fresh scoped verification use the documented Porting environment and
`PORTING_WORKFLOW=plans/sparse-rules-workflow.json` in the current project store.
