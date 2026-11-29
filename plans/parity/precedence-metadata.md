# Completed feature — precedence metadata and constructors

**Archived b5eba1e baseline evidence.** The current vendor is `6e5d75d`;
use [the upgrade plan](upstream-upgrade.md) for current contracts and ordering.

## Where we are

- **Status:** completed for b5eba1e only; current required constructors differ.
- **Implementation checkpoint:** the metadata feature commit containing this
  plan follows `7f078e4`. Precedence usage remains committed in `650ed4e`.
- **Implemented:** all five nullable metadata readers/writers, no-argument and
  optional keyword construction, current-rank comparisons, and ordering errors
  for exactly one omitted rank. The original five-position API remains available.
- **Validation:** 16 precedence specs and 28 focused integration examples pass.
  Paired Ruby/Crystal probes agree on defaults, writers, alias mutation, nil
  resets, partial construction, comparisons, and usage; only Counter differs.
- **Next feature:** [Counter bounds and integer domain](counter-bounds.md).

The [main plan](../parity.md) owns current gate results and subsequent work.

## Source and characterization evidence

Pinned source: `lrama/lib/lrama/grammar/precedence.rb`, ruby/lrama
`b5eba1e35c19ad0911b486fe31acf16f4217b7da` (`v0.7.1-11-gb5eba1e`).
There is no dedicated upstream Precedence spec; characterize the checked-in Ruby
class rather than inferring its behavior from Crystal's current types.

Direct Ruby probes on 2026-11-28 confirmed:

| Observation | Ruby result |
| --- | --- |
| `Precedence.new.to_h` | All five fields are `nil`: type, symbol, precedence, s_value, lineno. |
| `Precedence.new(precedence: 1)` | Rank is 1; every omitted member is `nil`. |
| Metadata setters | `type=`, `symbol=`, `precedence=`, `s_value=`, and `lineno=` all exist. |
| Empty `<=>` empty | `0` |
| Empty `<=>` rank 1, or rank 1 `<=>` empty | `nil` |
| Empty `<` rank 1 | Raises `ArgumentError` because values are incomparable. |
| Same rank, different associativity metadata | `==` returns `true` via Comparable. |
| Change rank from 1 to 2 through the writer | Comparison with rank 1 changes immediately to `1`. |

Reproduce without the full Ruby bundle:

```bash
ruby -r ./lrama/lib/lrama/grammar/precedence -e \
  'p Lrama::Grammar::Precedence.new.to_h'
```

Use the mise Ruby environment from [Resuming work](../../docs/resuming.md) for
upstream RSpec and broader Ruby probes.

## Files and consumers

- Implement: `src/lrama/grammar/precedence.cr`.
- Characterize: `spec/grammar_precedence_spec.cr`; reuse `declaration_precedence`
  and `declaration_conflict` for fully populated values and usage-list checks.
- Construction: `src/lrama/grammar.cr` (`add_left`, `add_right`, `add_precedence`,
  `add_nonassoc`) supplies the existing positional API. Preserve compatibility or
  deliberately migrate every caller together.
- Comparison: `src/lrama/states.cr` resolves shift/reduce conflicts using `<` and
  `>`; characterize incomplete-rank behavior before changing comparison types.
- Nullable symbol use: `src/lrama/reporter/precedences.cr` and the spec conflict
  helper currently dereference `precedence.symbol` directly.
- Diagnostics: `src/lrama/grammar.cr` and
  `src/lrama/warnings/useless_precedence.cr` interpolate metadata.
- Probe: `scripts/audit/declaration_contracts.cr` narrows the prepared rank and
  constructs a rank-only keyword comparison object, matching the Ruby probe.

These consumers were checked in the completed feature; rescan on future API changes.

## Completed characterization coverage

1. All five writer APIs, shared alias mutation, replacement values, and resetting
   every member to nil.
2. No-argument, individual keyword, explicit-nil, fully populated, and legacy
   five-position construction. Zero and empty-string values remain present.
3. Numeric, omitted/omitted, and omitted/present ranks; equality ignores unrelated
   metadata, while all four ordering operators reject incomparable pairs.
4. Metadata mutations retain usage-list identity, conflict contents, and counts.
5. Nil duplicate-name keys match Ruby, and real grammar/reporter consumers reject
   missing symbols through explicit native guards.

No grammar/state ID widening or arbitrary Ruby-object fields were added. The
remaining domains are documented below instead of earning class-level signoff.
Counter bounds remain the next separate feature.

## Acceptance and validation

Run the repository baseline gates first, then focused checks:

```bash
export CRYSTAL_CACHE_DIR="$PWD/.crystal-cache"
mkdir -p temp
crystal spec spec/grammar_precedence_spec.cr spec/reporter_precedences_spec.cr \
  spec/ielr_states_spec.cr spec/warnings_spec.cr spec/golden_output_spec.cr
ruby scripts/audit/declaration_contracts.rb > temp/declaration-ruby.txt
crystal run scripts/audit/declaration_contracts.cr > temp/declaration-crystal.txt
diff -u temp/declaration-ruby.txt temp/declaration-crystal.txt
crystal tool format --check scripts/audit/declaration_contracts.cr
./bin/ameba scripts/audit/declaration_contracts.cr
```

Expanded metadata, Reference, and usage observations agree. The probe diff now
contains only the Counter overflow lines.

Completion gates are `make lint`, `make test`, `make inventory`,
`make build`, `make spec-logos`, and `make spec-alys`. All eight Precedence ledger
rows were reviewed: five mark/predicate rows remain ported and three
class/namespace fragments remain partial. Regex discovery omits `<=>`; IDs and
backend are unchanged.

## Remaining boundaries and native integration

This feature does not sign off arbitrary-precision rank/line values or generic
Ruby Struct operations (including `eql?`/hash/container APIs). The three
class/namespace inventory fragments remain partial; the five usage methods stay
ported. The supported metadata types are `Symbol?`, `Grammar::Symbol?`, `Int32?`,
`String?`, and `Int32?` respectively.

Duplicate-name validation accepts nil keys, matching Ruby's Hash behavior.
Grammar preparation and used-precedence reporting require a symbol and now raise
an explicit native `Exception` with `Precedence symbol not initialized` if it is
missing. Ruby instead fails through nil dereference with `NoMethodError`. This
native diagnostic adaptation avoids unsafe assertions or silent omission;
exact exception parity for invalid consumer objects is not claimed.

The missing-writer spec failed before implementation, and constructor specs
failed to compile against the original required five-argument signature. Crystal's
Comparable source confirmed that nil ordering would otherwise return false;
explicit overrides now raise Ruby-compatible `ArgumentError` for all four
ordering operators. Existing usage identity/content assertions remain intact.

Three touched consumer methods now have partial ledger entries rather than
remaining unaudited/missing: sorting, duplicate validation, and report output.
The existing sort also uses zero for an absent symbol number and retains a mutable
precedence array, while Ruby sorts raw numbers and freezes the array. These
pre-existing collection/number behaviors were not changed or signed off here;
return to them in the remaining grammar frontend audit. Reporting's complete
IELR/deduplication/order surface likewise remains outside this metadata feature.
