# Action reference quoting and comments — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Implemented boundary

UserCode now excludes ordinary quoted/character literals, escaped quote contents,
line comments (including LF/CRLF continuations), and block comments through their
end or EOF. One scanner and one cached reference array serve the entire body.
Typed member tags and all dollar/location/index forms retain their capture fields.

Native Crystal actions also exclude hash comments and scan real interpolation
expressions inside double-quoted text. Escaped interpolation markers stay literal;
expression scanning tracks brace depth and recursively handles nested quoted text,
comments and interpolation. References keep offsets in the original body, not a
substring. These are explicit native extensions, not claims of C-string parity.
In particular, C preprocessor lines are not a supported native action language.

References use character offsets. Native generator reduction/error-token splices
and the existing Grammar::Code helper now slice by characters rather than bytes,
so multibyte text before references is preserved. The tagged C-style RuleAction
helper needed explicit Tag narrowing to compile; that valid-tag path is now tested.
Its broader C/union/constructor contracts remain partial.

The generated nested-interpolation fixture exposed a second premature return in
Lexer#lex_c_code: the generic terminator check ignored nesting for `}`. That path
now defers brace termination to the depth-aware guard. Nested-body snapshots and
native tests cover capture through the outer delimiter. This does not sign off
all action-body literal/comment lexing; the remaining delimiter issue is below.

## Characterization and verification

`make spec-quoting` runs spec/integration/action_reference_quoting.sh:

- 22 source-compatible direct reference cases compare every reference field,
  selected lexeme and cache identity with Ruby, in both grammar frontends. Cases
  cover ordinary/escaped/unterminated literals, comments/continuations, typed refs
  and character offsets after multibyte comments/literals.
- One paired multibyte C-style translation and two nested-body captures bring
  the complete unfiltered shared output to 25 observations per frontend.
- Twelve native-only cases independently assert expected selections for Crystal
  interpolation/hash comments, escaped markers, nested quoted/hash expressions,
  typed refs and multibyte prefixes. They are not filtered into the C comparison.
- A generated program preserves literal fake refs, escaped interpolation, Unicode
  and nested interpolation values. Both grammar frontends emit identical source;
  default and Logos generated lexers compile and execute exact expected output.
  Existing plural-param generated programs also remain passing.

The initial fixture exposed a latent tagged C-helper compile error (saved in
compile-intake.log). After the type narrowing, 35 new tests produced 23 failures;
36 final tests now pass, including the added nested-body guard test. Scratch
intakes, paired/native output, generated source and executables live under
temp/action-reference-quoting. No old assertions were weakened.

Closeout gates: lint (149 files), native/Logos suites (339 examples each), build,
inventory (1,294 declarations / 453 tests; regex), all scoped oracles, generated
params/lexers and Alys. Focused upstream UserCode/lexer/Code RSpec passes 132
examples with mise Ruby 4.0.10. Reference and shard pins are unchanged; no
regex-automata runtime allocation issue surfaced.

## Remaining boundaries and next area

This scanner handles ordinary quotes and interpolation; percent literals,
heredocs, regex literal syntax and full Crystal parsing are not signed off.
Ruby arbitrary numeric/object domains and invalid mutable reference metadata
remain partial. General grammar-file Unicode column conventions are separate
from the now-tested character coordinates inside UserCode.

Reference exclusion happens after body capture. The existing action lexer can
still truncate a body when an escaped quote or comment contains `}`. Direct
intakes reproduce this separately; the next [action-body lexing](action-body-lexing.md)
feature protects literal/comment contents and tracks their source spans before
reference binding. Do not weaken the completed reference or generated-program
fixtures to hide that earlier-phase gap.
