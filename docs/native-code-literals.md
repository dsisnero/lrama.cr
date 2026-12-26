# Native Crystal lexical islands

Native `.crg` actions, converters and fenced code share
`Lrama::NativeCode::Scanner`. It is a lexical boundary scanner, not a complete
Crystal parser. The generated program is still checked by the Crystal compiler.
The implementation is qualified against the installed Crystal 1.22.3 compiler
with real generated execution. It does not claim support for every Ruby literal
or all Crystal syntax.

## Literal text and executable interpolation

The scanner marks executable character positions separately from literal payload.
The same decisions govern action capture, converter block endings, location
lowering, value/location reference extraction, code normalization and emission.
The original strings are never replaced with a byte mask.

Protected forms include:

- Slash regex literals in operand positions, including escapes and `i`, `m`, `x`
  options. A closing delimiter in a regex class needs escaping just as it does
  in the installed Crystal lexer; classes do not override lexical delimiters.
- Double-quoted strings, chars, backtick command literals, plain symbol literals,
  and `#` comments. Comments cannot close a converter or interpolation.
- `%q`, `%Q`, `%r`, `%w`, `%W`, `%i`, `%x`, and untyped percent strings with
  `()`, `[]`, `{}`, `<>`, or `| |` delimiters. Paired delimiters nest; escaped
  delimiters remain literal. `%q`, `%w` and `%i` do not interpolate.
- Crystal `<<-NAME` and `<<-'NAME'` heredocs with ASCII identifier delimiters,
  including multiple headers on a line. Headers leave following code executable; bodies and terminators retain
  their relative indentation. Single-quoted heredoc bodies are opaque.

In interpolating forms, only the body of `#{...}` is executable. Its nested code
braces, quotes, regexes, comments and interpolations are scanned recursively.
Real `$1`, `@1`, named `@binding` and `@span` references in that code still bind
and validate normally. Surrounding `$1` or `@binding` text stays literal.
Escaped interpolation markers remain literal. `%x` and backtick protection does
not execute commands during generation; the maintained execution fixture checks
their types with `typeof`, without executing the command literals.

Known binding names are passed from parsing/lowering through the native
`UserCode` metadata, inline expansion and parameterized-rule copies. Converter
parameters are known locals too. This context prevents compact division of a
bound value from being classified as a command-argument regex.

## Slash and keyword decisions

At the start of an operand (including after assignment, punctuation/operators,
and expression-introducing keywords), slash opens a regex. After a value it is
division; `//` is Crystal floor division. Operator-method calls such as `./(...)`
and `.%(...)` keep their arguments executable. Numeric values and explicit
positional references can use compact division, as can known bound locals.

A spaced slash after an otherwise ambiguous word/method, with no space after
that slash and a closing slash on the same line, is diagnosed instead of guessed.
Use `method(/regex/)` or `method(%r(...))` for a command argument, or spaces
around division. Arbitrary local-variable and method resolution is not attempted.
This is an explicit lexical boundary, not a claim to reproduce the compiler's
entire contextual parser.

Converter block capture counts executable block keywords. Literal `end`, `:end`,
`end:` keys and `.end` method calls cannot close the converter; modifier
conditionals do not add a block. Interpolation remains inside its literal token
for outer capture. Fenced `>>>` text inside a literal/heredoc is not a closing
fence. Grammar token-pattern regexes remain the separate regex-automata DSL;
they are not embedded Crystal code.

## Indentation, bytes and diagnostics

Executable code receives the existing generated indentation. Payload lines
inside multiline literals are not indented, dedented or right-trimmed. Newlines
inside literals, including CRLF and trailing spaces, remain intact. Heredoc
bodies and terminators move together by staying unchanged, so the compiler's
heredoc dedentation preserves their value.

Offsets use character indices, matching `StringScanner#offset` and grammar
reference columns. Reference extraction reads the original UTF-8 string, so
multibyte text does not shift replacement boundaries. Lexical diagnostics during
capture use original file line/character columns before code normalization.
This is distinct from claiming that every transformed action has a general
source map: generated preludes and the existing native semantic/error boundaries
remain outside such a claim.

Ruby-only percent forms/delimiters, `<<~`/quoted non-Crystal heredoc forms, C block
comments and Crystal macro islands have explicit native diagnostics. Plain
`<<NAME` is not a Crystal heredoc in this contract; Crystal shift syntax remains
code. Use supported Crystal heredocs rather than relying on Ruby capture rules.
Unterminated literals/interpolations/heredocs report their opening occurrence.
Semantic/type errors and syntax beyond this lexical contract remain the native
compiler's responsibility.

## Compatibility and acceptance

`Lexer::Token::UserCode` keeps its source-compatible mode by default. Native
lowering opts in explicitly and retains that choice through copies. The existing
C-comment/quote/reference characterization behavior is preserved; this phase
makes no new claim that source-shaped `.y` action capture is a complete Crystal
parser. Its existing native generated-action, typed-value, parameter and CLI
fixtures remain required controls.

`make spec-native-code-literals` (alias `make spec-correctness-c4`) runs 49
maintained examples, including the original three seeds. The generated companion
`make spec-native-code-literals-runtime` is required by `make spec-crg`: both
CLI frontend configurations, both generated lexer backends, locations off/on, typed values,
inline/parameterized rules and converters execute 37 Boolean checks per
configuration, including a negative control. [Phase evidence](receipts/native-code-literals/README.md).
