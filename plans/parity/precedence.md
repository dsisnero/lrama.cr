# Next feature — precedence usage parity

## Where we are

- **Status:** active next feature; implementation not started. The mismatch
  is reproduced by committed audit probes.
- **Implementation checkpoint:** `48630e1` restored shared Reference mutation,
  parameterized renaming, and named-reference lookup. Those fixes are complete.
- **Current focus:** usage collections and predicates only. Metadata writers and
  optional constructor fields are a separate subsequent feature.
- **Next steps:** add failing usage regressions, implement lazy/content-based
  tracking, adapt nullable-reader callers, then run the feature and repo gates.

The [main plan](../parity.md) owns overall order and current gate results.

## Source of truth and files

Upstream: `ruby/lrama v0.7.1-11-gb5eba1e`, commit
`b5eba1e35c19ad0911b486fe31acf16f4217b7da`. Keep the checkout unchanged.

| File | Why to read it |
| --- | --- |
| `lrama/lib/lrama/grammar/precedence.rb` | Normative lazy readers, append behavior, and predicates |
| `src/lrama/grammar/precedence.cr` | Eager arrays and cached counters currently drift |
| `spec/grammar_precedence_spec.cr` | Four passing common-contract specs and reusable conflict fixtures |
| `src/lrama/reporter/precedences.cr` | Calls `uniq` on usage arrays; needs narrowing if readers become nullable |
| `src/lrama/states.cr` | Marks LALR/IELR usage during conflict resolution |
| `src/lrama/warnings/useless_precedence.cr` | Consumes usage predicates for warnings |
| `spec/reporter_precedences_spec.cr` | Reporter regression coverage |
| `spec/ielr_states_spec.cr` | Real IELR usage coverage |
| `spec/warnings_spec.cr` | Warning behavior coverage |
| `scripts/audit/declaration_contracts.cr` | Direct reader mutation needs a nil-safe guard after the API change |
| `scripts/audit/declaration_contracts.rb` | Runs the pinned Ruby implementation as the comparison oracle |

The [declaration audit](declaration-contracts.md) has the observed differences.
Its table is historical at `8246457`; its Reference findings were fixed later.

## First red tests

Extend `spec/grammar_precedence_spec.cr` using `declaration_precedence` and
`declaration_conflict`. Assert upstream behavior, not the current counters:

1. Both usage readers are `nil` before their first mark; all predicates are false.
2. Marking LALR creates only its list, appends the supplied conflict, and returns
   that list. IELR remains nil. Repeat with the modes reversed.
3. Repeated marks retain duplicate entries in insertion order.
4. After marking, retain the exposed list and clear it. Its mode predicate becomes
   false; `used_by?` reflects whether the other mode still has entries.
5. Append/remove through the retained list without calling a mark method.
   Predicates must reflect its actual contents for both LALR and IELR.
6. If retaining the port's extra `used_by_lalr_count`/`used_by_ielr_count` readers,
   derive their values from current collection size; no existing consumer outside
   this class currently uses them. Do not keep stale cached counts.

The first and fourth tests fail today: native readers start as `[]`, and a list
cleared after conflict marking still reports used. The committed probe reproduces
both differences with a real computed expression grammar.

## Implementation and acceptance

- Follow upstream's lazy list initialization and content-based predicates.
- Preserve conflict object identity, append order, duplicates, and independent modes.
- Narrow nullable usage readers at consumers; preserve report/warning behavior.
  A predicate call alone will not narrow a subsequent getter call in Crystal.
- Update the native audit probe's post-mark collection access with an explicit
  nil guard; a missing list after the fixture's conflict mark should be an error.
- Keep the existing comparison tests and typed metadata behavior passing.
- Review the eight existing `lib/lrama/grammar/precedence.rb` ledger rows.
  Mark only verified methods complete; class/namespace fragments stay partial
  while the metadata/constructor gap is open. Regex omits `<=>`; preserve IDs.
- Mark this feature plan complete and refresh its **Where we are** block, the
  main plan, and audit report after verification. Name metadata parity as the next
  feature in the main plan. Use the
  [repository definition of done](../../AGENTS.md#definition-of-done).

## Commands from the repository root

Start with the baseline checklist in [Resuming work](../../docs/resuming.md).
Focused checks and the paired observations are:

```bash
export CRYSTAL_CACHE_DIR="$PWD/.crystal-cache"
mkdir -p temp
crystal spec spec/grammar_precedence_spec.cr
crystal spec spec/reporter_precedences_spec.cr spec/ielr_states_spec.cr \
  spec/warnings_spec.cr spec/golden_output_spec.cr
ruby scripts/audit/declaration_contracts.rb > temp/declaration-ruby.txt
crystal run scripts/audit/declaration_contracts.cr > temp/declaration-crystal.txt
diff -u temp/declaration-ruby.txt temp/declaration-crystal.txt
```

The diff exits 1 while other audited gaps remain. After this feature, initial
usage readers and the cleared-list predicate must agree. Rank-setter and Counter
lines can still differ; Reference lines must continue to agree.

Run `make spec-logos` after the regular repo gates to compile both lexer paths,
and lint/format the changed audit probe explicitly because it is outside `src/`
and `spec/`:

```bash
crystal tool format --check scripts/audit/declaration_contracts.cr
./bin/ameba scripts/audit/declaration_contracts.cr
```

## Subsequent features

1. Precedence metadata writers and optional constructor behavior: characterize
   omitted fields, mutability, and comparison behavior against Ruby before changing
   nullable types or claiming the whole class ported.
2. Counter bounds: advancing from Int32::MAX currently raises before returning,
   while Ruby grows. Consider rule/id consumers together; changing Counter alone
   to arbitrary precision can break the typed grammar/state API.
3. Remaining rule-builder branches (midrule, ambiguity, forward references) are
   still partial despite the completed named-reference mutation fix.
