# Active next feature — Counter bounds and integer domain

## Where we are

- **Status:** next active feature after Symbol::Id/Type; implementation unstarted.
- **Completed prerequisites:** shared Reference, current Precedence metadata and
  usage, and [Symbol::Id/nullable Type](symbol-id-type.md). Normal grammar/report
  regressions pass; broader frontend gaps remain in the upgrade plan.
- **Confirmed gap:** `Counter.new(Int32::MAX).increment` raises before returning
  its saved value. Ruby returns that value and continues above the Int32 range.
- **First action:** characterize boundary sequences and inspect the rule-ID
  consumers before choosing storage/return types. Do not merely move overflow
  from Int32::MAX to Int64::MAX and call it arbitrary-precision parity.

## Source and consumers

The pinned oracle is `lrama/lib/lrama/grammar/counter.rb` at ruby/lrama
`6e5d75d9679195e0973e87b7d0736da0dfb6549c` (`v0.8.0-193-g6e5d75d9`).
Counter source is byte-identical to b5eba1e; earlier boundary evidence carries.

- Implementation and current specs: `src/lrama/grammar/counter.cr`,
  `spec/grammar_counter_spec.cr`.
- `src/lrama/grammar.cr` constructs rule and midrule counters and passes rule
  increments to `Grammar::Rule.new`.
- `src/lrama/grammar/rule_builder.cr` passes increments to rule IDs and interpolates
  midrule values into symbol names.
- `src/lrama/grammar/rule.cr` and state/codegen consumers currently expect Int32
  IDs. Trace those boundaries before widening public return types.
- `scripts/audit/declaration_contracts.{rb,cr}` already demonstrate the maximum
  boundary; metadata, Reference, and usage lines now agree across languages.

Existing specs cover previous-value returns, negative/zero sequences, independent
instances, and increments up to Int32::MAX - 1. They intentionally do not enshrine
native overflow as expected Ruby behavior.

## First red tests and acceptance

1. From Int32::MAX - 1, expect that value, Int32::MAX, then Int32::MAX + 1.
2. Characterize construction outside Int32, negative boundaries, and repeated
   increments beyond the selected machine width using the actual Ruby oracle.
3. Preserve independent instances and previous-value return order.
4. If standalone counters support arbitrary precision while grammar/state IDs
   remain bounded, use explicit checked boundary adapters and test them. Never
   silently truncate/wrap IDs, skip large values, or pretend the entire grammar
   domain widened because the Counter helper did.
5. Preserve normal rule-building and generated midrule names. Add regression
   coverage at changed ID consumers, not just the isolated helper.

After focused red/green cycles, run `make lint`, `make test`, `make inventory`,
`make build`, `make spec-identity`, `make spec-precedence`, `make spec-logos`,
and `make spec-alys`. Rerun the paired declaration
probes; their Counter lines should agree for the supported contract; the remaining
action capability difference is tracked separately. Constructors, Id and Type
contracts now have separate passing Ruby/native oracle checks. Update the
five Counter ledger rows and keep any unresolved domain restrictions explicit.
Follow the repository definition of done and commit the feature atomically.

## Following work

Return to the remaining grammar frontend audit, especially rule-builder midrule,
ambiguity, and forward-reference branches, plus `sort_precedence` array freezing
and absent-number behavior. Native Ruby discovery/reconciliation
remains a separate tooling limitation, not behavioral signoff evidence.
