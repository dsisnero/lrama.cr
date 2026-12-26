# Migrating `.y` grammars to `.crg`

`.crg` is the Crystal-native grammar frontend. It lowers into the same
`Grammar`, `States`, `TableBuilder` and `Generator::Crystal` pipeline as `.y`,
so parser behavior, LALR/IELR/PSLR analysis, reports and recovery stay shared.
Start with a small grammar and migrate incrementally; the `.y` frontend remains
supported.

## Quick mapping

PSLR directive entries below describe conceptual equivalents. The native `.y`
frontend does not yet accept upstream `%token-pattern`/`%lex-prec` syntax; use the
supported native `%lexer` extension or `.crg` declarations, and keep syntax
compatibility separate from runtime conformance. [Verified boundaries](pslr-verification.md).


| `.y` syntax | `.crg` syntax |
| --- | --- |
| `%token NAME` / `%type` | `tokens do token NAME : Type = /pattern/ ... end` and rule return types |
| `%lexer { token ... skip ... }` | `tokens do ... end`; converters use `do \|text\| ... end` |
| `keywords BEGIN, END` | `keywords BEGIN, END` / `keywords case_insensitive: BEGIN` |
| `%left PLUS` / `%nonassoc EQ` | `precedence do left PLUS end` / `nonassoc EQ` |
| `start: rule ;` | `rule start : ReturnType \| ... end` |
| `$$ = $1 + $3` | Bind values (`l: expr, "+", r: expr => l + r`) or use `$1`/`$3` |
| `%locations`, `@1`, `@$` | `locations`, named binding spans `@name`, production span `@span` |
| `%param (x : T)` / `%parse-param` / `%lex-param` | `params do common x : T / parse ... / lex ... end` |
| `%after-shift f` and other hooks | `hooks do after_shift :f ... end` |
| `%initial-action { ... }` | `initial do ... end` |
| `%define lr.type ielr` | `lr :ielr` (`:lalr`, `:ielr`, `:pslr`) |
| `%define parse.lac full` | Automatic for `lr :pslr`; explicit opt-in for other LR modes |
| `%lex-prec A <~ B` | `lex_prec A <~ B` inside `tokens do` |
| `%lex-tie A, B` / `%lex-no-tie A, B` | `lex_tie A, B` / `lex_no_tie A, B` |
| `%token-pattern YYLAYOUT_WS /.../` | `token YYLAYOUT_WS : String = /.../` (auto-detected as layout) |
| `%error-token { $$ = expr; } NAME` | `error_token NAME => expr` inside `tokens do` |
| `%on_error_reduce expr stmt` | `on_error_reduce expr, stmt` (repeatable priority groups) |
| `alt %prec NAME` | `| @[precedence(:NAME)] ... => ...` on the alternative |
| `error` in a rule | `| error => ...` (same recovery runtime) |
| `prologue` / `epilogue` | `prologue <<< ... >>>` / `epilogue <<< ... >>>` |
| runtime `require` in prologue | Automatic: generated `.crg` parsers always require the runtime (`native.require` can override/disable) |

## Before and after

`.y`:

```yacc
%{
require "../src/lrama/runtime"
%}
%token NUM PLUS
%left PLUS
%lexer {
  skip /[ \t\r\n]+/
  token NUM /[0-9]+/ int
  token PLUS "+"
}
%%
start: expr { $$ = $1; };
expr: NUM { $$ = $1; }
    | expr PLUS NUM { $$ = $1.as(Int32) + $3.as(Int32); }
    ;
%%
```

`.crg`:

```crystal
grammar Calc
  start start
  lr :lalr

  tokens do
    skip /[ \t\r\n]+/
    token NUM : Int32 = /[0-9]+/ do |text|
      text.to_i32
    end
    token PLUS : String = "+"
  end

  precedence do
    left PLUS
  end

  rule start : Int32
    | n: expr => n
  end

  rule expr : Int32
    | n: NUM => n
    | l: expr, PLUS, r: NUM => l + r
  end
end
```

Generate and run the same way as `.y`:

```bash
crystal run src/lrama/main.cr -- examples/minilang.crg -o examples/minilang_parser.cr
crystal build examples/minilang_parser.cr -o temp/minilang_parser
temp/minilang_parser < examples/minilang_input.txt
```

## Common conveniences

- Named bindings infer Crystal casts; explicit `$n` references remain available.
- EBNF helpers: `item?`, `item*`, `item+`, `(...)`, `separated_list`,
  `separated_nonempty_list`, `option`, `preceded`, `terminated`, `delimited`.
- Parameterized and generic rules: `rule pair(item)`, `rule wrap<T>(item : T)`.
- `@[inline]` expands a rule; `@[precedence(:unary)]` overrides rule precedence,
  and `| @[precedence(:name)] ...` overrides one alternative's precedence.
- `error_token NAME => expression` declares a typed repair value for a token
  (for example `error_token INTEGER => 1` or `error_token TEXT => "?"`).
- Action expressions can be one-liners (`=> expr`) or fenced blocks
  (`=> <<< ... >>>`). Fenced blocks and converter `do` blocks accept Crystal
  strings, comments and heredocs; `#` starts a `.crg` line comment.
- Named `YYLAYOUT*` tokens are scanner-only layout tokens: they are injected
  into PSLR profiles, discarded by generated lexers, and must not appear in
  grammar rules.
- `.crg` grammars do not need to write `require` for `lrama/runtime`: the
  generated parser always requires it (`native.require` can override the path or
  disable the automatic require). Explicit `require` lines remain available for
  additional dependencies.
- Generated parsers attach Codespan labels to syntax/recovery diagnostics and
  render rich source snippets with `parser.render_diagnostics(file_name)` or
  `parser.emit_diagnostics(io, file_name)`; no manual location assembly is
  required.
- `layout` rules accumulate their text for the next token converter/action via
  `layout_text` and `layout_length`.
- `on_error_reduce` marks nonterminals eligible for Menhir-style extra
  reductions on invalid lookahead; later directives have higher priority.

## Intentional `.crg` boundaries

- Top-level `.crg` comments use `#`; `/* ... */` is not a grammar comment.
- The generated parser class name comes from the output filename
  (`minilang_parser.cr` -> `MinilangParser`), as with `.y`.
- `@[public]` and fallible `=>?` actions are reserved syntax without a runtime
  effect yet; nonprimitive typed tokens without `error_token` repair values are
  skipped during repair insertion instead of inserting `nil`.
- Logos generated lexers support `INITIAL` only; `.crg` stateful lexers use the
  default generated DFA backend.
- PSLR compatibility still uses per-origin conflict-pair annotations rather
  than exhaustive scanner-FSA prefix groups. See
  [crystal-generator.md](crystal-generator.md) for current gaps and next steps.
- See [minilang.crg](../examples/minilang.crg) for a compact example and
  [ical.crg](../examples/ical.crg) for an advanced RFC 5545 parser with typed
  AST/prologue helpers, parameters, hooks, alternative precedence, error
  recovery and custom repair values.
