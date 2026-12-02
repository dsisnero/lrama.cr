# Counter bounds and integer domain — complete

Baseline: ruby/lrama `v0.8.0-193-g6e5d75d9`,
`6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Counter contract

Counter accepts native primitive integers and BigInt and returns the previous
value before each increment, matching Ruby Integer sequences without a fixed
upper bound. In-range construction stores Int32; increment promotes at Int32::MAX
to the standard library's GMP-backed BigInt. Already-large positive or negative
seeds retain arbitrary precision. Previously returned values and shared seeds
are not mutated. Ordinary small counters retain primitive addition; no performance
speedup is claimed.

The first boundary regression reproduced overflow while incrementing from
Int32::MAX - 1. Current specs cover that boundary, Int128::MIN, UInt128::MAX,
101-digit positive/negative seeds, independent counters, and retained return values.
`make spec-counter` compares nine four-value sequences directly with the pinned
Ruby class (36 returned values). Inputs live in `spec/fixtures/counter_seeds.txt`.

## Explicit bounded consumer adapter

Rule IDs in Grammar::Rule, state analysis, tables and code generation remain
Int32. Both numeric consumers (`Grammar#add_accept_rule` and
`RuleBuilder#build_rules`) use `Counter#increment_rule_id`. It checks the current
value before consuming it, returns Int32 on success, and raises OverflowError
with the offending value outside Int32's range. It does not wrap, truncate, skip
values or silently widen the rest of the grammar model.

The adapter accepts Int32::MAX, then rejects the following value while leaving it
available to ordinary `increment`. Lower-bound checks are covered too. RuleBuilder
specs exercise the real construction path, verify no failed rule is installed,
and preserve the rejected value. Midrule counters remain unbounded because their
values enter symbol names; a real midrule expansion above UInt128::MAX preserves
its full decimal name while generated rule IDs remain 0 and 1.

This adapter is a native extension and an explicit grammar-domain restriction,
not a claim that upstream Ruby grammar IDs are bounded. The five Counter rows
are ported within their intended integer contract; wider grammar/RuleBuilder rows
remain partial or unaudited.

## Verification and evidence

```bash
make lint
make test
make inventory
make build
make spec-counter
make spec-identity
make spec-precedence
make spec-logos
make spec-alys
(cd lrama && GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 \
  PATH="$HOME/.local/share/mise/installs/ruby/latest/bin:$PATH" \
  bundle exec rspec spec/lrama/grammar/rule_builder_spec.rb)
```

Native and Logos suites pass 154 examples; focused upstream RuleBuilder RSpec
passes 17 examples. Lint covers 138 maintained files. Inventory remains regex,
1,294 declarations / 453 test rows; reference and dependency pins are unchanged.
Building now links GMP via Crystal's standard `big` library; no shard was added.

Saved [Ruby sequences](counter-bounds/ruby.txt) and
[Crystal sequences](counter-bounds/crystal.txt) agree. The current paired
[declaration Ruby probe](counter-bounds/declaration-ruby.txt) and
[native probe](counter-bounds/declaration-crystal.txt) now agree on Counter too;
at this checkpoint the remaining differences were the two action API capability
flags. The following [RHS/action feature](grammar-nodes-actions.md) resolves them
and saves matching complete probe output; these Counter snapshots are historical. Historical
transition and previous feature snapshots remain unchanged.

`make spec-counter` runs the two checked-in audit scripts, uses `RUBY` when set,
and keeps scratch output in `temp/counter/`. It complements native boundary and
consumer specs; a matching standalone Counter probe alone does not sign off the
entire grammar integer domain.

## Following areas

[RHS nodes/actions](grammar-nodes-actions.md) is now complete. [Rule identity/location lowering](rule-lowering.md) is complete, retaining this
checked adapter. [Declaration/evaluation](declaration-evaluation.md) is next. Broader parser/state
work and native Ruby discovery remain separate.
