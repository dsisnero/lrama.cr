# Grammar declaration contract audit

**Archived b5eba1e baseline evidence.** The current vendor is `6e5d75d`;
use [the upgrade plan](upstream-upgrade.md) for current contracts and ordering.

Audited 2026-11-28 against `ruby/lrama`
`b5eba1e35c19ad0911b486fe31acf16f4217b7da` (`v0.7.1-11-gb5eba1e`).
Current ordering and gate results live in [the parity plan](../parity.md).

## Scope and evidence

Read the pinned `grammar/precedence.rb`, `grammar/reference.rb`, and
`grammar/counter.rb`, then inspected their Crystal counterparts and consumers.
There are no dedicated upstream specs for these three declaration classes.
Existing upstream user-code and parser specs exercise them indirectly.

At audit checkpoint `8246457`, the focused Crystal suite had 12 examples,
including the previous counter test:

- Four precedence examples cover numeric comparisons, initially unused predicates,
  repeated LALR uses, and independent LALR/IELR tracking through the mark methods.
- Four reference examples cover all constructor fields/defaults, name-before-number
  selection (including empty strings and zero), local field updates, and value
  equality/source-span distinctions.
- Four counter examples cover previous-value returns, negative/zero sequences,
  independent instances, and successful increments near the Int32 boundary.

These are common-contract tests. They do not assert the known incorrect behaviors
below as desired behavior, and their success does not close those gaps.

## Differences recorded at the audit checkpoint

The committed probes run the actual pinned Ruby classes and the native classes.
The table records their outputs at `8246457`; rerunning now reflects Reference,
precedence usage, and metadata fixes below. They build the same small expression
grammar for precedence use and bind parameterized action `$X` to argument `NUM`.

| Observation | Pinned Ruby | Crystal at `8246457` |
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

### Reference mutation (fixed after the audit)

Ruby Reference is a mutable Struct instance; at the audit checkpoint Crystal
Reference was a value struct. Assignment and array iteration copied its fields.
Mutation performed by
`Grammar::Parameterized::Rhs#resolve_user_code` therefore disappeared from the
cached reference array. `Grammar::RuleBuilder#numberize_references` uses the same
mutation pattern and now has regression coverage.

Ruby exposes writers for every Struct member. The follow-up implementation now
uses a shared mutable Crystal class with all seven typed member writers, explicit
`dup` isolation, exact-class field equality, and consistent native hashing. The
paired probes now agree for reference aliasing, writer availability, and binding.
Named-reference candidate lookup was also made eager and nil-safe, matching Ruby
array lookup rather than consuming a lazy iterator before reading its first item.

All four Reference declaration-file rows are now ported with code/spec evidence;
`Rhs#resolve_user_code` is separately ported. Rule-builder numbering remains
partial because its remaining midrule/ambiguity/forward-reference behavior has
not been fully characterized. Counter bounds and the additional typed/Struct
boundaries described below remain open.

### Precedence usage (fixed after the audit)

Crystal now matches Ruby's lazy, independent usage arrays and content-based
predicates. Marks return the shared list and retain conflict identity, insertion
order, and duplicates. Direct clear/append/remove mutations update predicates
and the port's extra count readers. Five characterization specs cover ordering
and usage; reporter, warning, IELR, and golden-output regression coverage passes.
The paired probes agree on initial `nil` readers and the cleared-list predicate.
All five discovered mark/predicate methods are ported; the three class/namespace
fragments remain partial. The `<=>` operator is absent from regex discovery and
is tested directly.

### Precedence metadata (fixed after the audit)

All five metadata members now accept nil defaults and shared typed writes.
No-argument and optional keyword construction match the oracle; the port's
five-position constructor remains supported. Comparison reads current ranks,
returns zero for two omitted ranks, and nil for a mixed omitted/present pair.
All four ordering operators raise `ArgumentError` for incomparable pairs rather
than inheriting Crystal Comparable's false result. Equal ranks compare equal
regardless of other metadata. Mutations do not replace or reset usage lists.

Sixteen precedence specs plus real reporting/preparation regressions cover the
new behavior; nil duplicate-name keys also match Ruby. Expanded paired probes
now differ only at Counter overflow. Native missing-symbol consumer diagnostics,
Int32 field limits, and the unaudited generic Struct surface are recorded in
[the completed metadata plan](precedence-metadata.md); the three class/namespace
rows remain partial. Three touched consumer methods also have partial ledger
evidence. No generic Struct/hash or arbitrary-precision claim is made.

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

## Inventory at the audit checkpoint

Reviewed 17 existing declaration rows: five Counter, eight Precedence, and four
Reference. Sixteen remained partial with precise gap notes and test refs;
only Reference.value was ported at that checkpoint. Namespace rows describe
their source-file fragment.
Generated discovery snapshots, IDs, parser mode, and upstream checkout are unchanged.
