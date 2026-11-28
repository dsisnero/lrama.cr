# Grammar declaration contract audit

Audited 2026-11-28 against `ruby/lrama`
`b5eba1e35c19ad0911b486fe31acf16f4217b7da` (`v0.7.1-11-gb5eba1e`).
Current ordering and gate results live in [the parity plan](../parity.md).

## Scope and evidence

Read the pinned `grammar/precedence.rb`, `grammar/reference.rb`, and
`grammar/counter.rb`, then inspected their Crystal counterparts and consumers.
There are no dedicated upstream specs for these three declaration classes.
Existing upstream user-code and parser specs exercise them indirectly.

The focused Crystal suite has 12 examples, including the previous counter test:

- Four precedence examples cover numeric comparisons, initially unused predicates,
  repeated LALR uses, and independent LALR/IELR tracking through the mark methods.
- Four reference examples cover all constructor fields/defaults, name-before-number
  selection (including empty strings and zero), local field updates, and value
  equality/source-span distinctions.
- Four counter examples cover previous-value returns, negative/zero sequences,
  independent instances, and successful increments near the Int32 boundary.

These are common-contract tests. They do not assert the known incorrect behaviors
below as desired behavior, and their success does not close those gaps.

## Confirmed differences

The committed probes run the actual pinned Ruby classes and the current native
classes. They build the same small expression grammar for precedence use and
bind the same parameterized action `$X` to argument `NUM`.

| Observation | Pinned Ruby | Current Crystal |
| --- | --- | --- |
| Precedence rank setter exists | `true` | `false` |
| Initial LALR usage reader | `nil` | `[]` |
| Usage predicate after recording a conflict | `true` | `true` |
| Usage predicate after clearing that collection | `false` | `true` |
| Original reference value after updating its alias | `Y` | `X` |
| Reference type setter exists | `true` | `false` |
| Name after parameterized binding `X` → `NUM` | `NUM` | `X` |
| Increment from 2,147,483,647 | Returns that value, then 2,147,483,648 | Raises `OverflowError` before returning |

The probes also agree on precedence ordering `[-1, 1, 0]`, reference values
`[nil, "", 0, "expr"]`, and counter sequence `[-2, -1, 0, 1]`.

### Reference mutation is the first implementation task

Ruby Reference is a mutable Struct instance; Crystal Reference is a value struct.
Assignment and array iteration copy the Crystal fields. Mutation performed by
`Grammar::Parameterized::Rhs#resolve_user_code` therefore disappears from the
cached reference array. `Grammar::RuleBuilder#numberize_references` uses the same
mutation pattern and needs regression coverage during the fix.

Ruby also exposes writers for every Struct member. Crystal currently exposes
writers only for `name`, `number`, and `index`; `type`, `ex_tag`, `first_column`,
and `last_column` are getter-only. The fix must preserve value equality while
restoring shared mutable references and the supported field API.

`Reference#value` itself matches the typed name/number contract and has concrete
spec evidence. Its ledger row is ported; the three enclosing file-fragment rows
remain partial. That method status does not certify reference container semantics.

### Precedence readers and predicates remain partial

Ruby creates its usage arrays lazily and derives predicates from their contents.
Crystal initializes arrays eagerly and uses separate counters for predicates.
Those counters become stale when callers mutate the exposed arrays. Ruby's
Struct metadata writers and optional constructor fields are also broader than
the current Crystal API. These differences remain open, not accepted divergences.
The `<=>` operator is absent from regex discovery and is tested directly.

### Counter bounds remain partial

Ruby Integer grows past the Int32 range. Crystal Counter stores Int32; advancing
from its maximum raises before returning the saved value. The shared rule/id
integer domain must be considered in the fix, rather than silently claiming
arbitrary-precision parity from the small-number tests.

## Reproduce

The probes are audit programs, not assertions that both implementations already
agree. Their differences are expected until the implementation tasks are closed.
Run from the repository root:

```bash
ruby scripts/audit/declaration_contracts.rb > temp/declaration-ruby.txt
CRYSTAL_CACHE_DIR="$PWD/.crystal-cache" \
  crystal run scripts/audit/declaration_contracts.cr > temp/declaration-crystal.txt
diff -u temp/declaration-ruby.txt temp/declaration-crystal.txt
```

The diff exits 1 while the documented differences remain. The ordinary specs run
with `make test`; the probe can be linted with
`./bin/ameba scripts/audit/declaration_contracts.cr`.

## Inventory policy

Reviewed 17 existing declaration rows: five Counter, eight Precedence, and four
Reference. Sixteen remain partial with precise gap notes and current test refs;
only Reference.value is ported. Namespace rows describe their source-file fragment.
Generated discovery snapshots, IDs, parser mode, and upstream checkout are unchanged.
