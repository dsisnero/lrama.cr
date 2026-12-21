# Token reference metadata and marking (complete)

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). The complete-port goal remains active.

## Source contract and Red/Green

Source `Lexer::Token::Base#referred` is an attr_accessor with no assignment in
initialize (`lrama/lib/lrama/lexer/token/base.rb:10-19`), so its initial value is nil.
The first focused Red failed to compile because native only exposed `referred?`.
After exposing nullable storage with the old initialization, the second Red observed
false instead of nil. Initializing nil makes all six focused tests pass. The setter
retains nil/false/true and returns the assigned value; native referred? explicitly
answers Boolean truthiness. Values, locations, display, equality and errors are
unchanged by metadata mutation.

Focused command: `CRYSTAL_CACHE_DIR=.crystal-cache/flags-spec crystal spec
spec/token_reference_metadata_spec.cr`. These are actual missing API/value Reds;
generated-language fixture compile/setup errors are not behavioral Reds.

## Marking and complete observations

The paired collector compares 56 observations in both frontends. Twenty-four
constructor records cover Base, Ident, Char, Str, Tag, Empty, Int and UserCode at
omitted/nil/located sites, with initial metadata, equality/display/error state and
six repeated nil/false/true assignments. The remaining records cover eight raw
and eight prepared action/reference/rule snapshots and sixteen LALR/IELR graphs including
ordered kernels, closure, transitions, reductions/lookaheads and defaults.

Numeric and named semantic references mark midrule code true and choose @ synthetic
names; unreferenced, location-only and quoted text preserve nil and $@ names.
Two-action cases distinguish referenced from unreferenced code. Parameterized and
inline raw/prepared snapshots retain the actual source behavior. Parameterized Rhs
stores one final action (`lrama/lib/lrama/grammar/parameterized/rhs.rb`); earlier raw
actions are not projected as extra lowered midrules. No additional parameterized
midrule support is claimed. Existing reference marking code needs no behavior
change: its native Boolean predicate still chooses exactly the same names.

Five source C and twenty native parses across both frontend/generated lexer modes
exercise unused, numeric, named, location-only and parameterized-composed midrules.
They observe mid value 12, final value 6 or 18, status 0 and location-only span 2:2.
The C test lexer explicitly supplies the same one-based coordinates as the native
scanner. Native nullable location access uses a guard that raises if absent before
checking both coordinates; no optional skip or fallback hides missing provenance.
The source's single-final-action parameterized domain and native nullable location
syntax are fixture boundaries, not production failures or weakened assertions.

## Boundaries, gates and next

Dynamic non-Boolean source setter inputs remain outside nullable Bool storage.
Source String freezing, native alias/guard extensions and wider token/builder
callable domains remain partial; constructor/marking evidence is not whole-class
completion. Three reviewed rows retain partial decisions and existing history;
no ported completion is applied. Ruby attribute accessors have no separate invented
source callable row in the current source-only discovery baseline.

Default/Logos suites pass 1,552 examples each; lint passes 208 files and both audit
helpers. Build/Alys and generated lexer checks pass. Upstream Lexer/UserCode/
RuleBuilder RSpec passes 107 examples. Existing lowering/mixed-reference/quoting
and full runtime trace acceptance checks are retained in the receipt archive.
Scoped verification/eligibility passes all three 56-case checks. Inventory validates
1,982 rows and typed worklist at revision 180, with the 17 source test-provider
warning baseline unchanged. Final generated execution and gate results are recorded
in [the receipt archive](../receipts/token-reference-metadata/README.md).
Next: [public rule code projections](rule-code-projections.md), beginning with
`translated_code(grammar)` returning nil for a no-action prepared rule.
