# Next feature — precedence metadata and constructors

## Where we are

- **Status:** active next feature; implementation has not started.
- **Completed prerequisite:** precedence usage tracking is committed in `650ed4e`.
  Keep its five characterization specs and nullable usage readers passing.
- **Current gap:** Crystal requires five positional, non-null metadata values and
  exposes readers only. Ruby accepts omitted keyword members and exposes writers.
- **First action:** after the baseline gates, add metadata characterization specs,
  then implement the smallest compatible API and adapt nullable consumers.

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
- Probe: `scripts/audit/declaration_contracts.cr` computes rank + 1 and constructs
  a comparison object positionally; narrow nullable values explicitly if needed.

Search all callers again when implementing; this list is a starting point.

## First red tests and implementation order

1. Assert all five writer APIs, then test visible mutation through a shared alias,
   including replacement symbol/type/text/rank/line values. The initial
   `responds_to?` assertions can expose the current missing writers without
   attempting to call a nonexistent method first.
2. Characterize no-argument, rank-only keyword, explicit-nil, and fully populated
   construction. A compile failure is a valid red test for an absent constructor.
3. Cover omission versus explicit nil for each metadata member. Preserve the
   supported typed domain; do not use fabricated defaults to hide absence.
4. Match rank comparisons for valid ranks, both omitted ranks, and one omitted
   rank, including equality and ordering errors. Distinguish `<=>` returning nil
   from ordering raising; do not turn incomparable values into equal rank zero.
5. Prove metadata mutation does not clear, copy, or mark usage collections.
6. Adapt the real constructors, state resolution, reporting, diagnostics, and
   audit program. Use explicit nil narrowing rather than unsafe assertions.

Do not silently widen all grammar/state IDs or implement arbitrary Ruby-object
fields in this feature. Any remaining numeric-domain or Struct-level behavior
must stay documented as a gap rather than earning an unsupported class-level
parity claim. Counter bounds remain the next separate feature.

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

After implementation, metadata observations should agree; Counter lines may still
differ. Reference and usage observations must continue to agree. Expand probes
when the existing rank-setter-only probe cannot demonstrate the new contracts.

Before completion, run `make lint`, `make test`, `make inventory`,
`make spec-logos`, and `make spec-alys`. Review all eight existing Precedence ledger
rows; its five mark/predicate rows are already ported, while three class/namespace
fragments remain partial. Regex discovery omits `<=>`; retain IDs and backend.
Update only justified statuses and references, refresh the plan/audit evidence,
and commit the whole feature before starting Counter work.
