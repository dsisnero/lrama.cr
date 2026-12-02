# Terminal declaration resolution — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Behavior and implementation

Symbols::Resolver#add_term now follows the pinned source's declaration order:
resolve identity/alias, reconcile an implicit string literal, reject occupied
nonzero codes, merge an existing symbol or apply code-zero replacement, then
create a new terminal when needed. One resolver remains responsible for all of
these effects.

- Repeated identities reuse the symbol and fill missing alias/tag/token code;
  repeating a numbered token does not erase previous metadata or precedence.
- Repeating a type is an error even when the incoming tag has the same text.
  Diagnostics retain both the new token's site and previous tag's site.
  Changing a previously assigned code is also an error.
- Occupied nonzero codes reject for replace=false and replace=true without
  renaming their existing owner. Code zero retains the special replacement path
  used to name EOF; its original object and symbol-number role are preserved.
- Extra aliases create string-literal symbols which later named declarations
  may absorb or delete. Literal renaming preserves object identity; deletion
  invalidates the cached aggregate. As upstream does, literal reconciliation
  happens before subsequent validation: a failing call can already have removed
  a literal. This is not a transaction/rollback guarantee.
- Grammar#add_term and both token/precedence evaluation paths pass source
  locations separately from location-free Symbol::Id. Native raw-token callers
  continue to work and infer their token's location.

Helpers in src/lrama/grammar/symbols/resolver.cr split the existing add_term path
for readability and lint complexity; there is no second resolver/evaluator.

## Characterization and validation

`make spec-terminals` reads spec/fixtures/terminals/resolution.json through paired
scripts/audit/terminal_resolution.{rb,cr}. All 69 JSON-line observations compare
exactly, including complete diagnostic whitespace; no output is filtered.
Twenty direct sequences cover metadata/identity reuse, tag/code conflicts, both
replacement modes, zero, alias lookup/literal reconciliation, absent current
sites and error priority. Each step populates the symbol cache first and records
terms, aggregate order and retained object references after success or failure.
Twenty parsed declaration cases cover %token/%left order, type redeclarations,
occupied/new/existing token codes, extra aliases and EOF.

At host 42017db, the new nine native specs produced six failures and one error;
the paired intake had 35 differing observations out of 69. The original native
intake omitted the then-unsupported location keyword; current probes pass it.
The focused specs now pass and include normalization of alias RHS references.
Scratch intake/red/green logs and regenerated current snapshots are under
temp/terminal-resolution. Upstream tests were read and preserved, including the
parser's four metadata-order cases and resolver duplicate-code assertions.

Current upstream resolver/parser RSpec passes 219 examples with mise Ruby
4.0.10. Native lint (144 files), native/Logos specs (186 examples each), build,
inventory and all seven scoped oracles pass; generated lexer and Alys checks
also pass. The entrypoint records current gates. Reference and shard pins are
unchanged; no regex-automata runtime allocation issue surfaced.

## Retained boundaries and next area

The add_term inventory row remains partial: native codes are Int32, tags are
located Lexer::Token::Tag values, and IDs are typed. Ruby's arbitrary-size
integers/unlocated or arbitrary tag objects are not accepted by this native
API. Ruby runtime errors map to native Exception; the paired scripts compare
messages and effects, not language-specific class names. Resolver aggregate
status remains partial; allocation, sorting/freezing, other helper contracts
and broader parser behavior are not signed off by this feature.

Following feature (now complete): [character codes and allocation](character-codes.md). Plural-param native
codegen and remaining parser/array contracts stay separate work; subsequent
state/output ordering remains in [the upgrade plan](upstream-upgrade.md).
