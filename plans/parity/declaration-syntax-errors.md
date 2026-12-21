# Shared declaration syntax-error contracts (complete)

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). The broader
[complete-port goal](port-completion.md) remains active after this phase.

## Source contract and behavior

`lrama/parser.y:9-211` separates initial prologue/require declarations, parser
options and grammar declarations; `:262-340`, `:382-457` constrain nonempty tag
and argument groups, and restrict rules-section declarations. Generated
`lrama/lib/lrama/parser.rb:662-710` supplies the actual parser and full token/EOF
errors. Native now rejects arbitrary ignored intake, bare inline bodies, leading
separators, misplaced prologues/require and parser options inside the rules section.

Required argument helpers, rule identifiers, nested parameterized arguments and
%prec report original offending tokens or EOF through the existing source-message
formatter. Each tag must introduce a nonempty group; the source's special
untagged-prefix precedence form accepts only one following tagged group. Empty
`%define name {}` preserves nil, including the closing-brace span. Native `%lexer`
and Crystal code extensions remain supported and execute through generated parsers.

The existing feature-flag spec had `%require` after `%locations`, which source
rejects. Its input now orders `%require` first; all flag mutation/inference assertions
remain intact. Neither parser exposes a public partial grammar on failure: source
assigns/evaluates nodes only after do_parse succeeds. Private in-progress nodes
are outside this public error contract; transactional private-state parity is not
claimed.

## Red and Green

`CRYSTAL_CACHE_DIR=.crystal-cache/flags-spec crystal spec spec/declaration_syntax_spec.cr`
first failed because bare `stray` raised nothing. Strict final intake made that
focused test pass. Expanded source-derived characterization recorded 90 examples,
58 failing assertions and one valid empty-define parse error. The next Red added
six failures for nested parameterized arguments and mixed precedence groups.

All 109 final focused cases pass. Initial spec/compiler setup corrections and
invalid C fixture setup are not Reds. Required tags were added to the generated
parameterized identity rule so the source emitter can resolve its semantic value;
no production behavior or assertion was weakened to make that setup compile.

## Observations, integration and boundaries

`make spec-declaration-syntax` compares 108 exact observations in both frontends:
98 full error messages/spans and ten accepted declarations, including ordered
node classes/sites, defines/flags/params, prepared rules and twenty LALR/IELR
state snapshots (kernels, transitions, reductions/lookaheads and defaults).
Acceptance covers empty defines, grouped tags, separators, prologue ordering,
protected nested code/comments, inline and parameterized rules, and declarations
inside the rules section. Frozen oracles come from the unchanged pinned source.

The 98 full per-language exception records retain source `Racc::ParseError` and
native `ParseError`; namespace/class identity is a documented boundary, never
normalized equality. Both fixtures are rechecked alongside message/state receipts.
The source's dynamic API/signatures and reusable parser lifecycle remain partial.

Actual CLI checks compare complete status/stdout/stderr/artifact outcomes for
106 shared cases. Two additional complete per-language records preserve C versus
Crystal `%param` syntax: the library accepts and retains the same raw parameter
text, but native generation requires `name : Type` and rejects these C parameters.
They remain outside shared CLI equality. One source C and four native executions
across both frontend/generated lexer modes print value 14/status 0 after initial
require, empty define and typed parameterized lowering. Generated language text
identity is not claimed.

## Gates, parity and next

Full default/Logos suites pass 1,546 examples each, lint passes 207 files, and
unchanged upstream lexer/Grammar/Parser RSpec passes 281 examples. Build/Alys and
generated-lexer checks pass. Declaration/integer/flag/directive/trivia/diagnostic
consumer gates pass. Inventory
validates 1,982 rows and typed worklist at revision 177, retaining the 17 source
test-provider report warning baseline. Verification/eligibility passes three
108-case checks. Final integration and ledger results are retained in
[the receipt archive](../receipts/declaration-syntax/README.md).
Parser class/parse/on_error rows retain scoped partial decisions, including the
source callback signature boundary; no new ported completion is applied.
Next: [token reference metadata and marking](token-reference-metadata.md), beginning
with the absent bare `referred` reader and source nil initial value.
