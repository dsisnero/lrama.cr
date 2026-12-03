# Directive token boundaries — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Source contract and fix

The pinned lexer rejects a directive prefix followed by `[-a-zA-Z0-9_.]`.
Native percent_pattern previously matched the known prefix and returned trailing
text as another token; Logos accepted arbitrary alphabetic directive names.
The new 434-case matrix failed 197 cases in the default frontend and 199 with
Logos before the fix.

Native percent_pattern now groups the alternatives and applies the source's
negative suffix check to the entire group. Logos still recognizes candidates
with its existing DFA, then validates percent names against the same scanner
pattern before advancing the grammar scanner or exposing a token. Symbol
markers `%{`, `%}` and `%%` retain their separate token contract. Unknown names
and invalid suffixes raise the complete source-backed error at the token start.

## Durable evidence

`spec/lexer_directives_spec.cr` checks 434 cases from the committed matrix.
The shared corpus covers all 32 source directives before EOF, whitespace,
newlines, tags, block/line comments and punctuation. Each name is also tested
with lowercase, uppercase, digit, underscore, hyphen and dot suffixes. Extra
cases cover unknown/case-sensitive names, malformed percent starts, preceding
tokens, indented failures and the three percent symbol markers.

`make spec-directives` compares all 426 shared token streams, semantic payloads,
source spans and complete errors with scripts/audit/lexer_directives.{rb,cr}.
Both frontends match Ruby without filtering. Eight native `%lexer` acceptance/
rejection cases are asserted in normal specs; their complete streams also agree
between frontends. Native `%lexer` remains an intentional language extension.

A grammar with `%token/* declared */NUM` and `%lexer{` generates identical source
from both frontends. Both generated lexer backends compile and execute the
expected value/status output. Reports and executables stay in temp/lexer-directives/.

Closeout gates: lint (152 files), native/Logos suites (857 examples each), build,
regex inventory (1,294 declarations / 453 tests), all scoped oracles, generated
programs/parameter checks and Alys. Focused vendored lexer/parser RSpec passes
268 examples. Reference/shard pins are unchanged; no runtime allocation defect
in regex-automata was demonstrated. Regex object APIs and mutable native
directive arrays remain outside whole-constant parity signoff.

## Next area

Continue with [Rule value/display contracts](rule-values.md), then broader
Rule/default/collection and resolver audits before state analysis. The source
and native implementations have inspected differences; characterize behavior
before making the next atomic change.
