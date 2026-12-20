# Source files, spans and diagnostic formatting — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Capability and acceptance

Make source-file line projection, partial-span coordinates and decorated public
Location diagnostics agree with the pinned source across ordinary text, empty
and trailing lines, tabs, Unicode, CRLF, multiline and end-of-file boundaries.
Keep native Int32 coordinates and Crystal String inspection/freezing boundaries
explicit. Do not reopen the deferred symbol resolver audit: only adapt existing
formatter consumers as required by the corrected newline contract.

Shared acceptance spans source-derived native specs, full paired public API
snapshots, both grammar frontends, exact library/CLI diagnostic output and
successful generated execution of grammars containing located actions. Preserve
all unaffected diagnostics, remove caller-specific newline compensation, record
scoped verification evidence and accurate canonical decisions, and pass lint,
tests, inventory, build, Logos and Alys. Commit and sync the complete phase.

## Implemented behavior

GrammarFile now implements Ruby's newline split projection: empty/all-newline
text produces no fields, trailing empty fields disappear, and interior blanks,
carriage returns and Unicode remain intact. Its cached array remains public and
mutable without changing the immutable native String. Inspect truncation and
path-based equality have current observations; the Ruby Text subclass itself is
not exposed by the native API.

Location formats exactly one final newline in both public caret and decorated
message APIs. Leading indentation uses an exclusive character slice, including
Ruby-compatible negative/clamped column behavior. Exclusive line ranges preserve
empty ranges and produce the same invalid-range messages. Empty/trailing source
rows no longer invent partial coordinates; unmatched endpoints retain `-1`.
Multiline/newline boundary updates and Unicode offsets agree with the source.
The native IO `to_s` overload also gives interpolation and IO output the same
coordinate display as direct `to_s`.

The lexer, grammar parser/evaluator, terminal diagnostic adapter and token-warning
formatter now consume the corrected newline contract directly. Previous newline
compensation was removed; lookup/resolver algorithms were not re-audited or changed.
This is an integration dependency of the formatter fix, not the deferred resolver
phase. Existing complete warning/error output is preserved.

## Source-derived acceptance

`make spec-source-locations` compares **55 complete observations** without message
normalization: ten source-file inputs, cache identity/mutation, thirteen spans and
31 partial-span queries. It covers empty/trailing/interior lines, CRLF, Unicode,
50/51-character inspection, path-based equality, interpolation, tabs, multiline
messages, negative columns, invalid ranges and unmatched coordinates. The initial
native specs failed on line splitting and final-newline behavior; all five new
native examples now pass. Four unchanged upstream Location RSpec examples pass.

The existing integrated matrices also pass with both grammar frontends:

- `spec-diagnostics`: 106 complete library warning observations and 34 exact CLI
  workflows; four generated programs execute empty/numeric input.
- `spec-directives`: 426 complete observations, native cases and generated lexer execution.
- `spec-trivia`: 41 complete observations, bounded malformed comments and generated execution.
- `spec-terminals`: full metadata, identity, error-message and failure-state comparisons.
- `spec-declarations`: ordered nodes/effects, epilogues and complete syntax diagnostics.

No source assertion, fixture or reference checkout changed. Default/Logos suites
pass **1,355 examples** each; lint covers **193 files**. Build, generated Logos,
Alys, canonical inventory and typed reconciliation/worklist pass at their existing
Ruby discovery-only boundaries. Original TSVs and dependency/reference pins remain.

## Evidence and remaining boundaries

[Receipt, completion record and assessment](../receipts/source-locations/README.md)
certify `GrammarFile#lines` for native UTF-8 String data. The class and its other
three audited methods, plus Location and its six public methods, remain partial:
native String inspection/type conventions, absent Ruby Text subclass, arbitrary
Ruby object/encoding inputs, Int32 coordinate/checked-arithmetic limits and native
exception class names are not silently promoted into full API parity. Failure
messages and all observed successful data are compared exactly.

```bash
make spec-source-locations
RUBY="$HOME/.local/share/mise/installs/ruby/latest/bin/ruby" make spec-diagnostics spec-directives spec-trivia spec-terminals spec-declarations
export PORTING_WORKFLOW=plans/locations-workflow.json
ruby scripts/porting.rb verify --request temp/verify.json
# Preview/apply complete only for the reviewed GrammarFile#lines policy.
unset PORTING_WORKFLOW
make inventory
```

[The reviewed mapping projection](../receipts/source-locations/reconciliation.json)
records the actual typed native declaration. Automatic reconciliation remains
`partial`: qualified Ruby `GrammarFile#lines` normalizes to `grammar_file_lines`
with a file-derived owner, while native extraction uses `lines` with its lexical
owner. The explicit reviewed policy/receipt binds the real implementation; this
is not automatic callable-mapping success or whole-class signoff.

The helper's new `ported` status came through `complete`, after preview and fresh
source/native execution. Eleven other decisions gained partial status/evidence
through revision-checked updates. The main plan owns the next grammar-root
projection phase; Set storage and the deferred resolver scope stay unchanged.
