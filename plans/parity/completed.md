# Completed parity checkpoints

**Archived b5eba1e baseline evidence.** The current vendor is `6e5d75d`;
use [the upgrade plan](upstream-upgrade.md) for current contracts and ordering.

> **Status: complete.** Historical implementation notes and validation results.
> Return to [the main plan](../parity.md) for current status and the active task.
> Read individual sections only when their provenance is needed.

## Logos integration update

- Logos updated from `39abc72` to `705b2d2` with regex-automata 0.2.1 and
  regex-syntax 0.5.0; unrelated locked shards remain unchanged.
- Grammar frontend reuses a cursor over the full input, synchronizes scanner byte
  positions, and avoids copying the remaining input for every token/lookahead.
- Generated lexer rules receive descending explicit priorities to preserve
  Lrama's earlier-rule tie-breaking, including skips. Table constants are excluded
  from the Logos compilation branch. Unsupported lexer states fail at compile time.
- `make spec-logos` covers both integrations using normal shard resolution.
- Six upstream lexer method rows are conservatively marked partial with code/spec
  evidence. Existing Crystal character-based columns remain a documented difference
  from upstream Ruby byte columns for Unicode; no full lexer parity is claimed.
- Current validation from the Logos commit: both frontend suites pass (83 examples);
  generated-lexer contract checks pass for both backends, including state rejection.
  The subsequent tooling update resolves the former lint/toolchain failures.

## Quality tooling update

- Ameba is locked to 1.7.0 and constrained to `~> 1.7.0`; `make lint` builds
  `bin/ameba` from that dependency instead of using a global installation.
- The declared Crystal minimum is 1.19.1, matching the existing Logos dependency.
- Recovery tests characterize error shifts, panic-stack popping, synchronization,
  follow-token fallback, direct/default-reduction repair simulation, and bounded
  repair search. Table lookup is shared without changing those contracts.
- Removed redundant returns/assignments and fixed style findings. Existing metric
  exemptions remain unchanged; no new exclusions or raised thresholds were added.
- This tooling/refactor task leaves curated ledger statuses unchanged. It does
  not close an upstream behavioral parity feature.

## Bitmap conversion update

- All four upstream bitmap examples have Crystal equivalents in
  `spec/bitmap_spec.cr`. Eight specs cover those cases plus negatives, duplicate
  and high positions, set algebra, array bounds, and mutation isolation.
- Constructors ignore negative bit positions, matching Ruby singleton shifts;
  `to_array` sorts a fresh array without mutating the stored set.
- The combined reporter golden changes one lookahead order. The updated entire
  report matches the pinned Ruby implementation byte for byte for the same grammar
  and reporting options; the previous golden preserved insertion order.
- The six bitmap declaration rows are `intentional_divergence`: Set(Int32)
  replaces raw integer bitsets, with an Int32 position domain. No claim of
  interchangeable Ruby/Crystal signatures is made. See
  [bitmap representation](../../docs/migration.md#bitmap-representation).
- Generated source/test snapshots remain unchanged.

Run the original Ruby tests without the unrelated Bundler development dependencies
from the repo root:

```bash
ruby -I lrama/lib -r lrama/bitmap -r rspec/autorun \
  -e 'load "lrama/spec/lrama/bitmap_spec.rb"'
```

## Grammar::Type equality update

- Equality now requires the same runtime class and equal `id` and `tag` tokens,
  matching pinned `lrama/lib/lrama/grammar/type.rb`. Token equality ignores source
  locations and preserves token-class distinctions.
- Eight specs in `spec/grammar_type_spec.cr` characterize constructor/getters,
  separate values, locations, differing ids/tags, token classes, subclasses,
  unrelated values, and the parsed declaration array assertion used upstream.
- There is no standalone upstream Type spec. Twelve checks run directly against
  the pinned Ruby classes confirmed the characterization results; they do not
  substitute for the still-unverified full upstream suite.
- Four existing declaration rows for this file are ported with code/spec refs.
  The regex vocabulary omits operator methods, so `==` is verified directly
  rather than inventing a discovery ID. Namespace rows cover only this fragment.
- Generated source/test snapshots and parser policy remain unchanged.

## Declaration contract audit and reference fix

[Declaration audit](declaration-contracts.md) preserves the paired results
from checkpoint `8246457`. The follow-up Reference fix restores shared mutations
and every typed field writer, preserving value equality, duplication, and native
hash consistency. Parameterized binding now changes `X` to `NUM`; rule-builder
numbering persists in cached references. Candidate lookup is materialized before
counting/reading it, and missing names raise a grammar error.

Eighteen focused examples cover Reference, action binding, and numbering. The
four Reference rows and `Rhs#resolve_user_code` are ported. Numbering stays partial
until its remaining branches are audited. Precedence collection/metadata behavior
and counter bounds remain open; the wider grammar audit is not complete.
