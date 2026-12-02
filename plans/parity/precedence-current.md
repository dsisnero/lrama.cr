# Current Precedence contract — complete

Baseline: ruby/lrama `v0.8.0-193-g6e5d75d9`,
`6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Behavior and scope

- Four required keywords: `type:`, `symbol:`, `precedence:`, `lineno:`.
  Explicit nil values and all four writers remain supported, as Ruby permits.
- Removed the retired `s_value` reader/writer/keyword and five-position native
  constructor. Native invalid calls fail during compilation; Ruby raises
  `ArgumentError` at runtime. This is the typed API adaptation, not runtime
  exception equivalence. Metadata uses native Symbol/Int32 domains.
- Grammar/parser callers use the required keywords. The four `add_*` helpers now
  take `(symbol, rank, lineno)`, matching current upstream argument shape.
- Duplicate validation keys by symbol object and reports `symbol.name`.
  Two distinct symbols with the same name do not collide. Repeated declarations
  retain the first declaration in their diagnostics. Unused warnings also read
  the symbol's current name, avoiding stale stored text after identity changes.
- Lazy usage-list identity, repeated uses, mutation, counts, nil comparison,
  conflict resolution, and precedence reports retain their regression assertions.

## Evidence and retired expectations

The constructor checker initially reproduced missing-key acceptance in native
code. Native specs reproduced retired readers/writers, wrong duplicate grouping,
and stale warning text before implementation. Afterward:

```bash
make spec-precedence
make lint
make test
make inventory
make build
make spec-logos
make spec-alys
```

`spec-precedence` compares ten constructor forms directly against the pinned Ruby
class and compares all `precedence.*` observations from the paired runtime probes.
Compiler failures must contain a constructor diagnostic; unrelated compiler errors
are not accepted as evidence. Set `RUBY=/path/to/ruby` if needed. Scratch snippets
and diagnostics live in `temp/precedence-contracts/`.

[Constructor results](precedence-current/constructors.txt),
[current Ruby output](precedence-current/declaration-ruby.txt) and
[native output](precedence-current/declaration-crystal.txt) agree on Precedence.
At this checkpoint whole-probe differences were the action API rename and
Counter overflow. Counter is now resolved in the following feature.
[Transition outputs](upstream-6e5d75d/) remain historical snapshots, not rewritten
signoff results. The new constructor/runtime target is separate from fast native
`make test` because negative compilation and a Ruby oracle are required.

The old metadata spec is preserved [verbatim](baselines/b5eba1e/grammar_precedence_spec.cr.txt)
from host `4efdafa`. Superseded assertions were omitted-key defaults, independent
optional keywords, stored text mutation, five-position construction, and grouping
by nil text. Nil comparisons now supply all four keywords explicitly. The old
multi-token validation fixtures reused a single `expr` symbol with differing text;
current fixtures use separate token symbols, as the upstream grammar specs do,
and retain the same diagnostic assertions.

## Limits retained visibly

Precedence's three aggregate class/namespace inventory rows remain partial:
Symbol::Id integration was queued here and is now complete in the following
feature; rank/line domains remain Int32 rather than
Ruby Integer. The initializer is ported within those declared native domains.
Duplicate validation remains partial for invalid nil-symbol exception behavior
(native explicit missing-symbol error versus Ruby NoMethodError). Sorting retains
a mutable native array, unlike upstream freezing. The missing-number fallback is
now removed; [normalization evidence](precedence-normalization.md) covers nil-key
comparisons, stable ordering and the explicit native collection contract.
These are not new constructor gaps and are not silently signed off here.

## Next

[Symbol identity and nullable Type tags](symbol-id-type.md) is now complete.
[Counter bounds](counter-bounds.md) and [RHS nodes/actions](grammar-nodes-actions.md)
are now complete; [Rule identity/location lowering](rule-lowering.md) is also complete;
[declaration/evaluation](declaration-evaluation.md) is next.
