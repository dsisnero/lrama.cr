# Character codes and symbol-number allocation — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Implemented boundary

Both native lexer backends now recognize the pinned character-literal syntax:
ASCII literals; escaped quotes, backslash, question mark and named control
characters; one-to-three octal digits; hexadecimal; four-digit Unicode and
eight-digit Unicode escapes. Malformed escapes and literal newlines reject in
lexing. Non-ASCII source characters retain the earlier located validation error.
Unexpected-token diagnostics now include the source's trailing newline.

The existing Symbols::Resolver allocates automatic token codes above both 256
and the largest explicit terminal code. The error token uses 256 when unoccupied;
otherwise it consumes the next automatic code. Term/nonterm symbol numbering
retains initially reserved numbers, and the used-number map initializes once,
as upstream does. No parallel allocator or lexer was introduced.

Character values are decoded and checked against 1..255 even when an explicit
token code is present. Valid explicit overrides remain intact. Named-token code
collisions reject during prepare; equivalent character spellings may share a
code. Large valid hexadecimal strings produce the same range diagnostic without
requiring arbitrary-size numeric storage. The decoder uses a case for fixed
escapes instead of constructing a lookup hash per character; no speedup is
claimed without a dedicated measurement.

## Characterization and checks

`make spec-characters` compares scripts/audit/character_codes.{rb,cr} using
spec/fixtures/characters/codes.json. All 97 observations agree with Ruby in both
the default and Logos backends, without output filtering:

- 64 parsed cases: 23 valid source spellings, 20 range failures (with/without
  explicit codes), eight malformed literals, three located non-ASCII cases,
  three named collisions and seven allocation/override/equivalence cases.
- Eleven direct resolver sequences, each observed over three allocation passes:
  explicit/automatic codes, error-code availability, equivalent characters,
  initial reserved numbers, added symbols, failures and the final Int32 code.
  Snapshots include exact error messages, parse-versus-prepare phase and full
  symbol number/token-code state after success or failure.

At host abea2ea, 48 new source-backed specs produced three failures and 34 errors;
the paired intake had 80 mismatches out of 97 observations. They now pass, along
with one native-only overflow-boundary spec (49 new specs total). Scratch intake,
red/green logs and generated snapshots remain under temp/character-codes.
Relevant source tests were ported without altering upstream assertions.

Closeout gates: native lint (145 files), native/Logos suites (235 examples each),
build, inventory (1,294 declarations / 453 tests; regex), all eight scoped
oracles, generated lexers and Alys. Current upstream resolver/parser RSpec passes
219 examples with mise Ruby 4.0.10. Reference and dependency pins are unchanged.
No regex-automata runtime allocation issue surfaced.

## Retained domains and source limitations

Native token codes and symbol numbers remain Int32. Allocation uses an Int64
cursor and checks before assigning an automatic code: exceeding Int32::MAX
raises OverflowError with the requested code rather than wrapping. An explicit
Int32::MAX with no required automatic code is valid. Ruby accepts arbitrary-size
codes, so allocator inventory rows remain partial; this is not full numeric-domain
parity. Character values themselves have the same 1..255 domain in both ports.

The private source reservation map includes a nil key for unnumbered symbols;
the typed native map tracks only actual Int32 reservations. Late external writes
to existing symbol numbers are not reindexed by either cached map. The direct
append_reserved sequence preserves that source behavior, including potential
duplicate numbers; initial reservations and ordinary append allocation are
separately covered. Broader resolver validation, unlocated/native object-domain
APIs, Unicode column conventions and array freezing remain outside this signoff.

Following feature (now complete): [precedence normalization and collections](precedence-normalization.md),
then remaining parser/runtime/state/output work in the upgrade plan's order.
