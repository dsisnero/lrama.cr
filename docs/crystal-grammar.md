# Crystal grammar DSL (`.crg`): research, syntax proposal, and implementation plan

See the [2026-12-28 design review](research/grammar-design-review-2026-12-28.md)
for rechecked generator comparisons, corrected contracts and recommended priorities.
This document mixes historical proposals with implementation notes; current status
is in `plans/parity.md`, and new ergonomics belongs on its dedicated child branch.

This document captures the design research and planned direction for a
Crystal-native parser-generator syntax on branch
`feat/crystal-generator-ergonomics`, building on the accepted generator core.
`main` remains the upstream/vendor-tracking
parity branch; the existing `.y` frontend stays supported on this branch while
the `.crg` frontend is developed.

Implementation status: Phase 1 core is implemented in `src/lrama/crg/` (typed
tokens/converters/keywords, precedence, params/hooks/initial, rules with named
bindings/actions/fences, EBNF and built-in combinators, parameterized and
type-parameterized user rules, `@[inline]` expansion, locations including string
interpolation, regex fragments, lexer states, error productions, annotations,
CLI `.crg` detection) with unit specs and `make spec-crg` execution coverage.
Structured `LexerSpec::TokenPattern` metadata and PSLR lexical declarations
(`symbol_set`, `lex_prec`, `lex_tie`, `lex_no_tie`, and `layout`) are parsed,
lowered and validated, `Lrama::LexicalConflictAnalyzer` reports pairwise
identity/length conflicts with witnesses and precedence/tie resolution, default
generated lexers support profile-aware `next_token(profile)` scanning with
`Lrama::Runtime::TokenProfile`, generated parsers expose per-state
profiles via `state_token_profile(state)`, parser lookahead uses those profiles
through `next_token_for` with plain `next_token` fallback, `lr :pslr` splits
lexical-inadequacy states with witness/split-state records and accepted-token
profiles, and `--report=pslr` plus validation expose unresolved inherent
conflicts. Named `YYLAYOUT*` tokens, scanner-accept rows/metrics, LAC,
upstream-derived PSLR fixture/benchmark suites, heredoc-aware action scanners,
synthetic helper hiding, safe repair fallback, the MiniLang example and
`.crg` vs `.y` benchmarks are implemented, along with automatic runtime
requires, layout-text accumulation for token actions and Codespan runtime
diagnostic spans. Remaining work and optional follow-ups are tracked in
[docs/crystal-generator.md](crystal-generator.md), including the ordered
borrowed-generator roadmap (diagnostics/recovery, upstream PSLR parity,
printer/destructor hooks, fallible actions, labeled alternatives, conflict/fuzz
tooling, Logos states/profiles, compact tables and optional ASDL red-green ASTs;
optional `--crystal-grammar`, custom repair syntax, and `@[public]`).

The goal is a grammar language that feels like Crystal/Ruby source, generates
idiomatic Crystal, gives full compiler checking inside actions, and maps cleanly
onto the existing LR/LALR/IELR engine and future PSLR(1) work.

---

## 1. Research notes

### 1.1 LALRPOP

References:
- [LALRPOP cheatsheet](https://lalrpop.github.io/lalrpop/cheatsheet.html)
- [LALRPOP macros](https://lalrpop.github.io/lalrpop/tutorial/006_macros.html)
- [LALRPOP error recovery](https://lalrpop.github.io/lalrpop/tutorial/008_error_recovery.html)

What works well:

- Typed rule signatures with alternatives:
  ```rust
  pub Expr: Box<Expr> = {
      <l:Expr> "+" <r:Expr> => Box::new(Expr::Add(l, r)),
      Factor,
  };
  ```
- Named captures (`<l:Expr>`), `=>` action expressions, fallible `=>?` actions.
- Built-in EBNF `?`, `*`, `+`, grouped macro repetitions, and macro families such
  as `Comma<T>`.
- Error recovery via `!`; parser parameters via `grammar(scale: isize);`;
  location captures `<left:@L> T <right:@R>`.
- Compact defaults: a rule with one semantic symbol forwards it without an
  explicit action.

What not to copy:

- Rust-specific `<name: Rule>` and `<>` splat syntax.
- Angle brackets in general: Crystal type syntax uses `Name(T)`, `T?`, and
  `A | B`.

### 1.2 Ragel

References:
- [Ragel User Guide: scanners](http://www.colm.net/files/colm-suite/2026.08/ragel-guide.html)
- [Ragel examples](https://github.com/bnoordhuis/ragel/tree/master/examples)

What works well:

- Lexing as a declarative list of patterns with actions:
  ```ragel
  main := |*
      ident => { return IDENT; };
      digit+ => { return NUMBER; };
      [ \t\n];
  *|;
  ```
- Longest-match semantics with source-order ties.
- Skip/layout patterns and named reusable pattern definitions.
- Actions can be attached to patterns; scanners can have states and call
  sub-machines.

What not to copy:

- Low-level transition embedding operators (`>`, `@`, `$`, `%`, `<`, `<>`) in
  the parser grammar. Those belong in the lexer layer if needed, not in the
  grammar author's everyday syntax.

### 1.3 ANTLR 4

References:
- [ANTLR lexer rules](https://github.com/antlr/antlr4/blob/master/doc/lexer-rules.md)
- [ANTLR grammar examples](https://github.com/antlr/antlr4)

What works well:

- Clean separation of parser and lexer rules; literal terminals can be used
  directly inside parser rules (`"+"`, `"("`, `";"`).
- `token : pattern -> skip;`, `fragment`, keywords, modes, and lexer commands
  are readable.
- Labeled alternatives (`# AdditionOrSubtraction`) are a natural later path to
  generated typed AST visitors/classes.
- Explicit `<assoc=right>` indicates associativity directly on an alternative.

What not to copy:

- Semicolon-terminated, brace-action-heavy grammar syntax.
- Requiring every literal to be declared as a separate uppercase token.
- Target-language action blocks that do not type-check against the generated
  parser API.

### 1.4 Menhir

References:
- [Menhir manual: syntax](https://gallium.inria.fr/~fpottier/menhir/manual.html)
- [Menhir new rule syntax summary](https://github.com/LexiFi/menhir/blob/master/doc/new-rule-syntax-summary.md)
- [Menhir standard library](https://gallium.inria.fr/~fpottier/menhir/standard.mly.html)

What works well:

- New syntax avoids `$1`:
  ```ocaml
  let expr :=
    | l = expr; PLUS; r = expr; { Add (l, r) }
    | n = INT; { Int n }
  ```
- Parameterized nonterminals and standard-library combinators:
  `option(X)`, `delimited(opening, X, closing)`, `separated_list(sep, X)`.
- EBNF operators `?`, `+`, `*` as sugar for library parameterized rules.
- `%inline` for removing intermediate nonterminals and resolving precedence
  conflicts cleanly.
- Locations available through integrated start/end positions rather than raw
  numeric references.

What not to copy:

- OCaml punctuation (`%%`, `let`, `:=`, `==`, `{ ... }` actions) as the
  primary Crystal syntax.
- `%public`/`%inline` percent keywords; Crystal annotations are more idiomatic.

### 1.5 Lemon

References:
- [Lemon grammar documentation](https://sqlite.org/src/doc/trunk/doc/lemon.html)

What works well:

- Named bindings on every symbol prevent positional mistakes:
  ```c
  expr(A) ::= expr(B) PLUS expr(C). { A = B + C; }
  ```
- Lemon warns about named bindings that are not used in an action, catching
  stale grammar edits.
- Free-form input; tokens and nonterminals are inferred from case instead of
  requiring large declaration sections.
- Rules are readable at a glance.

What not to copy:

- C braces, `.` rule terminators, and C-style `%token_type`/`%type` directives.
- Losing typed payload declarations entirely: Crystal needs explicit token and
  rule types for static checking.

### 1.6 Lrama PSLR direction

References (local copies and section map: [papers/README.md](papers/README.md)):
- PSLR dissertation:
  [PSLR(1): Pseudo-Scannerless Minimal LR(1)](papers/pslr1-denny-2010.pdf)
  (Joel E. Denny, Clemson University, May 2010; local PDF, 122 pages,
  SHA-256 `da0049cc…32a9`). Original landing page:
  <https://open.clemson.edu/all_dissertations/519>.
- IELR(1) foundation paper:
  [The IELR(1) algorithm](papers/ielr1-scp-2010.pdf)
  (Denny & Malloy, *Science of Computer Programming* 75(11):943–979, 2010;
  local PDF, 37 pages, SHA-256 `fcfe7199…5183`).
- Upstream Lrama experimental PSLR notes:
  [`ydah/lrama` `pslr_parser` NEWS](https://github.com/ydah/lrama/blob/pslr_parser/NEWS.md)

Important corrections to the simplified sketch often circulated:

- PSLR is **pseudo-scannerless**, not classic scannerless parsing. It still uses
  a scanner/FSA, but only considers tokens acceptable in the current parser
  state: Definition 3.1.1 requires the pseudo-scanner to select from
  `M(ξ, acc(sp))` for the current parser state `sp`.
- PSLR is an extension of IELR(1): state splitting must eliminate not only
  parser shift/reduce and reduce/reduce inadequacies but also lexical
  ambiguities introduced by merged lookahead states (Definition 3.4.1;
  simplified Definition 3.4.3 and Theorem 3.4.2 establish merge-stable lexical
  precedence compatibility).
- Conflict resolution is richer than a valid-token bitmask:
  - identity vs length conflicts; Definitions 3.2.3/3.2.4 define
    `<~ = <- ∧ -~`, `<< = <- ∧ -<`, `<s = <- ∧ -s`, with `-~` longest and `-s`
    shortest match symmetric in operand order;
  - `%lex-prec`-style lexical precedence; unresolved complete pseudo-scanner
    conflicts must be reported rather than silently resolved by declaration order
    (§3.2.2/§3.2.4);
  - `%lex-tie`/`%lex-no-tie` relations and tie closure; tied tokens expand
    `acc(sp)` and may introduce new conflicts requiring `%lex-prec` (§3.3);
  - layout tokens (`YYLAYOUT*`), added to every `acc(sp)` and discarded with
    scanner restart (§3.6);
  - error/fallback scanner rows over all token patterns `T0`, then a
    one-character fallback token when no match exists (§3.5.1);
  - lookahead correction (LAC) and state-aware error handling for delayed errors
    from state merging, default reductions, and error actions (§3.5.2).
- Upstream experimental syntax includes directives such as
  `%define lr.type pslr`, `%token-pattern`, `%token-action`, `%lex-prec`,
  `%lex-tie`, `%lex-no-tie`, `%symbol-set`, `%define api.pslr.lexer generated`,
  `%define api.pslr.state-member`, and `%define parse.lac`.

Design consequences:

- Store token definitions as structured pattern/automaton IR, not opaque regex
  strings, so we can compute overlaps and generate state-profile scanners.
- Keep parser state tables accessible to the lexer/scanner API, while keeping
  the existing `next_token` path for ordinary LALR/IELR parsers.
- Extend the existing IELR annotations/splitting machinery rather than rewriting
  state construction from scratch.
- Align `.crg` lexical declarations with upstream PSLR directive semantics when
  the vendor implementation is ported.
- Ground compatibility and fallback decisions in the dissertation definitions
  (local copies in [papers/README.md](papers/README.md)): PSLR compatibility
  currently evaluates conflict-pair accepted match sets per annotated origin
  with Definition 3.4.1 empty-side compatibility and Theorem 3.4.2
  merge-stability, propagated through all-state lookahead paths; exhaustive
  scanner-FSA prefix groups remain pending; PSLR profile
  fallback to full-universe lexically-resolved scanning and one-byte `YYUNDEF`
  (§3.5.1), runtime `lex_prec`/tie candidate diagnostics, scanner-accept
  row/fallback tables and report metrics (§3.2.6–3.2.8), named `YYLAYOUT*`
  layout tokens/profile injection/discard (§3.6), parser-side LAC (§3.5.2,
  enabled for `lr :pslr` and opt-in via `%define parse.lac full`), and
  upstream-derived PSLR fixture/benchmark suites are implemented.

### 1.7 Logos as lexer inspiration

The repository already has optional Logos integrations and benchmark data:

- [SQL Logos benchmark](../benchmarks/perf_sql_logos_latest.md): default
  generated table lexer ~18.7 ms vs Logos generated lexer ~18.9 ms (essentially
  parity).
- Cold-run Logos profiling in
  [Alys macOS notes](patches/alys-macos.md) showed regex-automata DFA
  construction allocations.
- Generated Logos lexers currently support only `INITIAL` state.

Decision: borrow Logos's declarative pattern style, not the Logos runtime as the
primary generated lexer. Keep the custom NFA -> DFA table lexer as the default
because it is fast, self-contained, supports lexer states, and is the right
foundation for PSLR state-profile scanning. Keep Logos optional for complex
regex cases.

---

## 2. Design principles

1. **No C/Bison boilerplate**: no `%%`, `%union`, `%type`, `<Type>`, `$1`, `$$`,
   `%left`, `%token`, or semicolon terminators.
2. **Read like Crystal/Ruby**: `end` blocks, `do ... end`, `#` comments,
   `name : Type` annotations, `name: value` captures, symbols, regexes,
   strings, and annotations.
3. **Full Crystal type syntax**: `AST::Expr`, `Array(AST::Stmt)`, `AST::Stmt?`,
   `Int32 | String`.
4. **Named bindings only**: no numeric slots in user actions.
5. **Crystal expressions, not strings**: actions are real Crystal code with
   typed local variables; generator synthesizes the semantic union.
6. **Built-in EBNF and combinators**: `?`, `*`, `+`, `separated_list`, etc., so
   users do not write repetitive helper rules.
7. **One clear token/lexer block** with typed payloads, converters, keywords,
   skip/layout rules, and future PSLR lexical controls.
8. **Safe multi-statement actions** via a non-Crystal fence (`<<< ... >>>`) so
   grammar structure and Crystal code cannot be confused.
9. **PSLR-ready architecture**: lexer/parser boundary is state/profile aware;
   token patterns live in structured IR.
10. **Reuse the engine**: lower `.crg` into existing `Grammar`/`States`/
    `TableBuilder`/`Generator::Crystal`; do not fork LR table generation.
11. **Keep `.y` working** as a compatibility path on this branch.
12. **Performance is measured**, not assumed: generated parser runtime and
    codegen timings must be compared against `.y` baselines.

---

## 3. Proposed `.crg` syntax

### 3.1 Complete MiniLang example

```crystal
# MiniLang.crg

grammar MiniLang

  start program
  locations
  lr :ielr          # later: :pslr
  expect 0

  tokens do
    skip /[ \t\r\n]+/                 # layout by default

    token INT : Int32 = /[0-9]+/ do |text|
      text.to_i32
    end

    token FLOAT : Float64 = /[0-9]+\.[0-9]+/ do |text|
      text.to_f64
    end

    token IDENT : String = /[a-zA-Z_][a-zA-Z0-9_]*/
    token STRING : String = /"[^"]*"/

    keywords case_insensitive: SELECT, FROM, WHERE, ORDER, BY
  end

  precedence do
    left  "+", "-"
    left  "*", "/"
    precedence :unary
    right "^"
    nonassoc "<", ">", "<=", ">="
  end

  params do
    common context : ParseContext
    parse options : ParseOptions
    lex source_name : String
  end

  hooks do
    after_shift :track_shift
    before_reduce :track_reduce
    after_reduce :track_reduce
    after_shift_error_token :track_error_shift
    after_pop_stack :track_pop
  end

  rule program : Program
    | stmts: stmt* => Program.new(stmts)
  end

  rule stmt : Stmt
    | e: expr, ";" => ExprStmt.new(e)
    | "if", "(", cond: expr, ")", then_b: stmt, else_b: ("else", stmt)? =>
        IfStmt.new(cond, then_b, else_b)
    | "return", value: expr? => ReturnStmt.new(value)
    | error, ";" => ErrorStmt.new
  end

  rule expr : Expr
    | n: INT => IntLit.new(n)
    | id: IDENT => Ident.new(id)
    | l: expr, "+", r: expr => BinOp.new(:add, l, r)
    | l: expr, "-", r: expr => BinOp.new(:sub, l, r)
    | l: expr, "*", r: expr => BinOp.new(:mul, l, r)
    | l: expr, "/", r: expr => BinOp.new(:div, l, r)
    | l: expr, "^", r: expr => BinOp.new(:pow, l, r)
    | callee: IDENT, "(", args: separated_list(",", expr), ")" =>
        Call.new(callee, args)
    | "(", e: expr, ")" => e
  end

  @[inline]
  rule neg : Expr
    | "-", e: expr => Neg.new(e)
  end

  @[precedence(:unary)]
  rule unary : Expr
    | "-", e: expr => Neg.new(e)
  end

  rule block : Block
    | "{", stmts: stmt*, "}" => <<<
        block = Block.new(stmts)
        block.mark_scoped
        block
      >>>
  end

end
```

### 3.2 iCalendar flavor

```crystal
grammar ICalendar

  start document
  locations

  tokens do
    skip /\r?\n[ \t]/         # folded content line

    token IDENT : String = /[A-Za-z][A-Za-z0-9-]*/
    token TEXT : String = /[^;,:="\\\r\n]+/
    token QSTRING : String = /"[^"\r\n]*"/

    keywords case_insensitive: BEGIN, END
  end

  rule document : Document
    | components: component* => Document.new(components)
  end

  rule component : Component
    | "BEGIN", ":", name: component_name, NEWLINE,
      body: body_item*,
      "END", ":", end_name: component_name, NEWLINE => <<<
        component = Component.new(name, body)
        check_component_end(component, end_name, @span)
        component
      >>>
  end

  rule property : Property
    | name: property_name, params: parameter*, ":", value: text_value, NEWLINE =>
        Property.new(name, params, value, @span)
  end

end
```

---

## 4. Syntax reference and semantics

### 4.1 Grammar header and settings

```crystal
grammar MiniLang
  start program
  locations
  lr :ielr
  expect 0
end
```

- Generated `.crg` parsers automatically require `lrama/runtime`; explicit
  `require` lines remain available for additional dependencies and
  `native.require` can override or disable the runtime require.
- `grammar Name`: declares grammar name and namespace metadata. Output parser
  class name still defaults from the `-o` filename for existing generator
  compatibility; a later setting can override it.
- `start symbol`: equivalent to `%start`.
- `locations`: enables location tracking and `@span`/`@name` refs.
- `lr :lalr | :ielr | :pslr`: analysis algorithm. `:pslr` adds
  lexical-inadequacy acceptance annotations over IELR splitting for
  lookahead-dependent conflicts, expanded scanner profiles, reports,
  scanner-accept rows/metrics (§3.2.6–3.2.8), named `YYLAYOUT*` layout tokens
  (§3.6), and default-on parser LAC (§3.5.2); fixture/benchmark coverage lives
  under `spec/fixtures/pslr` and `scripts/benchmarks/pslr_generated.sh`.
- `expect N`: equivalent to `%expect N`.
- `on_error_reduce NAME, ...`: repeatable Menhir-style extra-reduction
  declarations. Each directive is a priority group (later groups higher); in
  states with a unique highest-priority ready reduce item, invalid lookahead
  falls back to that reduction instead of erroring immediately (§4.1.8).

### 4.2 Tokens block

```crystal
tokens do
  skip /[ \t\r\n]+/
  layout /\r?\n[ \t]/          # stored as an explicit :layout token pattern

  token INT : Int32 = /[0-9]+/ do |text|
    text.to_i32
  end

  token IDENT : String = /[a-zA-Z_][a-zA-Z0-9_]*/
  token STRING : String = /"[^"]*"/

  keywords case_insensitive: SELECT, FROM
  keyword BEGIN, END
  symbol_set KEYWORDS = SELECT, FROM, BEGIN, END

  state STRING
  token STRING_OPEN : String = /"/ in: INITIAL do |text|
    self.begin(STATE_STRING)
    text
  end
  token STRING_BODY : String = /[^"]+/ in: STRING
  token STRING_CLOSE : String = /"/ in: STRING do |text|
    self.begin(STATE_INITIAL)
    text
  end

  lex_prec IDENT <~ KEYWORDS
  lex_tie IDENT, KEYWORDS
  lex_no_tie ANGLE, RSHIFT
end
```

- `token NAME : Type = pattern` declares a named terminal and its payload type.
- Optional `do |text| ... end` converter block maps matched text to `Type`; the
  generator emits it as a per-token converter, matching PSLR `%token-action`
  capabilities.
- `keywords` declares keyword terminals; `case_insensitive` controls matching.
- Literal terminals (`"+"`, `"{"`, `";"`) used directly in rules are
  auto-registered. They have `String` matched-text values when bound and are
  ignored for grouping results unless explicitly bound.
- `skip` and `layout` patterns are consumed and not returned to the parser;
  `layout` is preserved as kind `:layout` in the structured `TokenPattern` IR
  and accumulates its matched text into `layout_text`/`layout_length` for the
  next token converter or action. Named token declarations whose names start
  with `YYLAYOUT` are automatically detected as layout tokens (kind `:layout`
  with name preserved): they are injected into every PSLR profile, discarded by
  generated lexers, included in PSLR conflict analysis/precedence, and rejected
  in grammar rules.
- `symbol_set NAME = TOKEN, ...` declares a reusable set of terminal names for
  lexical declarations (members must be declared tokens/keywords). `yyall` is a
  built-in operand meaning every token pattern in declaration order.
- `error_token NAME => expression` declares a custom typed repair value for a
  token when `-e` error recovery inserts it; `@[precedence(:name)]` before an
  alternative overrides that alternative's precedence (while the rule-level
  annotation applies to all alternatives). See
  [examples/ical.crg](../examples/ical.crg) for both.
- `lex_prec LEFT OP RIGHT` declares PSLR lexical precedence using upstream
  operator spellings:

  | Operator | Identity conflict | Length conflict |
  |---|---|---|
  | `<~` | right token wins | longest match wins |
  | `<-` | right token wins | — |
  | `-~` | — | longest match wins |
  | `<<` | right token wins | right token wins |
  | `-<` | — | right token wins |
  | `<s` | right token wins | shortest match wins |
  | `-s` | — | shortest match wins |

  Operands may be a token name, a `symbol_set`, or `yyall`; set operands expand
  to token pairs (self pairs from expansion are ignored, while identical
  operands such as `A <~ A` are rejected). Lowering validates unknown operands,
  contradictory length modes for a token pair, and cycles in identity or
  right-wins length precedence, reporting source locations and both conflicting
  declarations.
- `lex_tie LEFT, RIGHT` and `lex_no_tie LEFT, RIGHT` record lexical tie and
  explicit no-tie declarations for operands (token, set, or `yyall`); lowering
  validates operands and stores the declaration in the structured IR. Runtime
  behavior and supported boundaries are described below and in
  [generator qualification](generator-qualification.md).
- `Lrama::LexicalConflictAnalyzer.new(lexer_spec).analyze` analyzes token
  patterns pairwise within shared lexer states (skip/layout patterns excluded)
  and returns `Lrama::LexicalConflict` records with kind `:identity` or
  `:length`, token names, shortest byte-string `witness`, matched lengths,
  states, and resolution (`:resolved` with winner/operator, `:tied`, `:no_tie`,
  or `:unresolved`). Identity precedence resolves the right token; length
  precedence resolves `:longest`/`:shortest` by witness match lengths or
  `:right` by token. Tie/no-tie matching expands `symbol_set` and `yyall`
  operands.
- `fragment NAME = /.../` declares reusable regex definitions referenced as
  `{NAME}` in token/skip patterns (references must be defined earlier).
- `state NAME` declares lexer states; rules default to `INITIAL` and can use
  `in: STATE` (or comma-separated states). Converter blocks execute in the
  generated lexer, so `self.begin(STATE_NAME)` switches states for following
  tokens. Logos-generated lexers still support only `INITIAL`.
- Lowered lexer metadata is available through `LexerSpec#token_patterns`
  (structured `TokenPattern` values: name, kind, source/regex AST, literal,
  value type/kind, converter, states, priority, line),
  `#lexical_precedences`, `#lexical_ties`, `#lexical_no_ties` and
  `#symbol_sets`. `LexerSpec::Rule` is a compatibility view over a
  `TokenPattern` for the existing generator and lexer builder.
- Default generated lexers expose `next_token(profile : Lrama::Runtime::TokenProfile)`.
  `TokenProfile` holds normalized accepted token symbols; profile scanning
  considers only accepted token rules plus skip/layout rules, selects longest
  match with rule-order ties, and returns tokens/errors like `next_token`.
  `LexerBuilder::Tables#accept_rules` retains every accepting rule per DFA state
  for this path. Logos generated lexers keep `next_token` on their INITIAL-only
  fallback and raise `"Logos generated lexer does not support token profiles"`
  for profile requests.
- Generated parsers emit `STATE_TOKEN_PROFILES` (sorted terminal numbers per
  state from `TableBuilder#state_token_profiles`) and expose
  `state_token_profile(state : Int32) : Lrama::Runtime::TokenProfile`, raising
  `"Unknown parser state: #{state}"` for out-of-range states. LALR/IELR
  profiles contain selected shift tokens; PSLR (`lr :pslr`) profiles union
  selected shifts, reduce lookaheads (`State#acceptable_reduce_lookahead`,
  including item-lookahead fallback for default reductions and empty-rule
  follow sets), remove nonassoc error tokens, inject `YYLAYOUT*` terminal
  numbers, and expand transitive `lex_tie` groups from `LexerSpec`. LALR/IELR
  parsers use ordinary `next_token` scanning; their shift-only profiles are
  metadata and remain available for explicit caller-directed scans. Only PSLR
  parser lookahead automatically calls
  `lexer.next_token_for(state_profile_for(current_state))` for a non-empty
  profile; `Runtime::Lexer#next_token_for`
  defaults to `next_token`, and generated default lexers fall back to plain
  `next_token` (with index/location rollback) when a profile scan matches no
  token. PSLR (`lr :pslr`) profile/fallback scanning applies generated
  rule-pair `lex_prec` identity/length precedence matrices (shortest,
  right-token, identity winners) before consuming one byte and returning
  `YYUNDEF` when no token matches (paper §3.5.1). `Lrama::ScannerAccepts`
  computes per-parser-state rows over each lexer-state FSA using complete
  conflict-profile resolution, tie-expanded profiles, layout/skip rows,
  unresolved conflict records, deterministic fallback rows (declaration order
  for unresolved complete conflicts), and path-dependent fallback profiles.
  Generated PSLR lexers emit `SCANNER_ACCEPTS`, `FALLBACK_SCANNER_ACCEPTS`,
  `FALLBACK_PROFILE_ACCEPTS` and `FALLBACK_PROFILE_NEXT`, parser state ids
  travel in `Runtime::TokenProfile`, and fallback scanning follows profile
  transitions so history-dependent winners match upstream behavior. Named `YYLAYOUT*` tokens are
  auto-detected as layout tokens, profile-injected after tie closure, discarded
  in generated lexers, represented as layout rows, and validated against
  rule usage; unresolved scanner conflicts are reported by `States#validate!`.
  Parser-side LAC (§3.5.2) is enabled for `lr :pslr` by default and opt-in via
  `%define parse.lac full` for LALR/IELR. Custom lexers and Logos therefore
  keep their plain lexing behavior.
- `--report=pslr` is an explicit opt-in report (excluded from `--report=all` to
  preserve existing snapshot output) that prints `PSLR Summary`,
  `PSLR Lexical Inadequacies` entries with state, conflict kind/tokens, witness,
  resolution and split state ids from `States#pslr_lexical_inadequacies`,
  `PSLR Useless %lex-prec Rules`, and (with `--report=states`) acceptable-token
  and scanner-accept/fallback-profile details. `States#validate!` logs
  `unresolved PSLR lexical conflict: ...` for inherent conflicts that state
  splitting cannot separate and raises `States::ConflictError`; split-resolved
  conflicts validate cleanly. The report also appends `PSLR Scanner Metrics`
  with profile, FSA/accepting-column, cell-kind, complete-conflict and
  split-core/state counts from `States#scanner_accepts`.

### 4.3 Precedence block

```crystal
precedence do
  left "+", "-"
  left "*", "/"
  right "^"
  nonassoc "<", ">"
end
```

- Declarations are ordered lowest to highest, matching existing
  `%left/%right/%nonassoc/%precedence` behavior.
- Binary alternatives use literal/named terminals directly in the RHS, so rule
  precedence comes naturally from the terminal symbol.
- Rule-level override uses an annotation:

```crystal
@[precedence(:unary)]
rule unary : Expr
  | "-", e: expr => Neg.new(e)
end
```

### 4.4 Rules and alternatives

```crystal
rule name(param1, param2) : ReturnType
  | alt1 => action1
  | alt2 => action2
end
```

- `ReturnType` is a Crystal type expression.
- `|` introduces alternatives; leading `|` is optional if there is one
  alternative.
- `@[inline]` marks a rule for inlining (Menhir/Lrama `%inline` semantics).
- `@[public]` exposes a rule for module/import boundaries later.
- A single-alternative rule may omit `|`:
  ```crystal
  rule program : Program
    stmts: stmt* => Program.new(stmts)
  end
  ```

### 4.5 Named bindings and default values

```crystal
| l: expr, "+", r: expr => BinOp.new(:add, l, r)
```

- `name: symbol` binds the semantic value of that symbol for the action.
- Generated `reduce` branch emits typed locals:
  ```crystal
  l = values[stack_base + 0].as(Expr)
  r = values[stack_base + 2].as(Expr)
  result = BinOp.new(:add, l, r)
  ```
- With an explicit action, unbound symbols do not introduce named action locals.
  Default actions still collect nonliteral semantic values as described below.
- If an alternative has no action:
  - zero semantic symbols -> `nil`
  - one semantic symbol -> forward its value
  - multiple semantic symbols -> Crystal tuple of their values in order
- Literal terminals contribute no value to default forwarding/grouping unless
  explicitly bound.

### 4.6 EBNF operators and groups

```crystal
expr?                           # Expr?
expr*                           # Array(Expr)
expr+                           # Array(Expr), non-empty
(stmt, ";")*                    # Array(Stmt) — literal ";" ignored
("else", stmt)?                 # Stmt?
(expr, ",", expr)               # Tuple(Expr, Expr)
```

Semantics:

- `X?` is optional and produces `T?` for `X : T`.
- `X*` and `X+` produce `Array(T)`.
- A parenthesized group's value is:
  - `Nil` if it has no semantic values,
  - the single semantic value if it has exactly one,
  - a Crystal `Tuple` of semantic values in order if there are multiple.
- Unbound literal punctuation is excluded from group collection.
- Groups and quantifiers desugar into synthetic helper rules with generated
  binding metadata. Current quantifier lowering allocates a unique helper per
  call; general helper sharing is not a public contract.
- Built-in combinators:
  - `separated_list(sep, item) : Array(Item)`
  - `separated_nonempty_list(sep, item) : Array(Item)`
  - `option(item) : Item?`
  - `delimited(open, item, close) : Item`
  - `preceded(open, item) : Item`
  - `terminated(item, close) : Item`
  These infer their element type from the concrete symbol argument.

### 4.7 Parameterized rules and type parameters

For the first implementation:

```crystal
rule separated(sep, item)
  | first: item, rest: (sep, item)* => [first] + rest
end
```

- The generator can infer `Array(ItemType)` from the actual `item` argument at
  instantiation time for built-ins and simple helper rules.
- Custom parameterized rules with non-inferable return types declare one:

```crystal
rule call_args(item) : Array(Expr)
  | first: item, rest: (",", item)* => [first] + rest
end
```

Type parameters in this form are already parsed and lowered:

```crystal
rule separated<T>(sep, item: T) : Array(T)
  ...
end
```

Type bindings are substituted during lowering, before Crystal type checking.
This does not imply arbitrary compiler-level generic inference. The `<T>` spelling
is retained for compatibility even though it differs from Crystal method syntax.

### 4.8 Actions

Single-expression action:

```crystal
| n: INT => IntLit.new(n)
```

Multi-statement action with non-Crystal fence:

```crystal
| s: stmt => <<<
    node = normalize_stmt(s)
    node.mark_semicolon
    node
  >>>
```

Fence rules:

- `<<<` and `>>>` delimit multi-statement action content. Recognition depends
  on the delimiter rules and Crystal-aware scanning below, not punctuation alone.
- The closing `>>>` must appear on its own line (indentation allowed).
- The `.crg` lexer scans action content with Crystal lexical awareness
  (strings, char literals, comments, heredocs, interpolation) while looking for
  the closing fence.
- Action bodies are emitted into generated reduction methods with rule source
  line comments preserved for Crystal compiler diagnostics; action/converter
  scanners handle strings, comments, interpolation and heredocs, and redundant
  action binding casts are deduplicated.
- Synthetic EBNF/instantiation helpers (`crg_ebnf`, `crg_sep_*`, `crg_inst_*`)
  are hidden from grammar/rules/states reports and linked diagrams.
- Nonprimitive typed tokens without repair values are skipped during error
  repair insertion via generated `repair_supported?` instead of inserting nil.
- Actions may reference bound locals, `@span` (production span), `@name`
  (binding span) when `locations` is enabled, and params/options/hooks from the
  grammar declaration.

### 4.9 Locations

When `locations` is enabled:

- `@span` is the full merged span of the current production.
- `@name` is the span of the RHS binding named `name`.
- These lower to `Lrama::Runtime::Location?` values and are exposed to generated
  action code without casts.

### 4.10 Error recovery

`error` is a built-in terminal in alternatives:

```crystal
rule stmt : Stmt
  | error, ";" => ErrorStmt.new
end
```

- Current CLI generation requires `-e` to enable recovery, including for `.crg`;
  an error production alone does not enable it. Automatic activation is a future
  design option, not implemented behavior.
- The built-in recovery error symbol currently carries nil, not a diagnostic
  object. A structured recovery context is proposed; diagnostics are available
  separately. Typed `error_token` repair values are a distinct mechanism.

### 4.11 Params, hooks, initial action

```crystal
params do
  common context : ParseContext
  parse options : ParseOptions
  lex source_name : String
end

hooks do
  after_shift :track_shift
  before_reduce :track_reduce
  after_reduce :track_reduce
  after_shift_error_token :track_error_shift
  after_pop_stack :track_pop
end

initial do
  context.started = true
end
```

- `common` maps to existing `%param` (both parser and lexer constructors).
- `parse` maps to `%parse-param`; `lex` maps to `%lex-param`.
- Hook names map to existing `%after-shift`, `%before-reduce`,
  `%after-reduce`, `%after-shift-error-token`, `%after-pop-stack`.
- `initial` maps to `%initial-action`; multi-line Crystal uses `do ... end`
  instead of a fence because this block is grammar-structured Crystal action.

### 4.12 Fallible actions and future sugar

Proposals below are not implemented syntax contracts:

- `=>?` for fallible/possibly-error semantic actions (LALRPOP inspiration).
- Annotation-style alternative labels, e.g. `@[label(:Name)]`, for metadata and
  optional CST traversal (ANTLR inspiration); `#` remains a comment. Semantic AST
  generation is a separate opt-in design.
- `fragment` patterns and regex composition inside `tokens do`.
- `state :name do ... end` lexer modes.
- `import`/module composition.

---

## 5. Mapping onto the existing Crystal implementation

We reuse the existing frontend/back-end pipeline wherever possible:

```
.crg source
  -> Crg::Lexer -> Crg::Parser -> Crg AST
  -> Crg::Lowerer
       -> Grammar nodes / symbols / rules / LexerSpec / parameterized rules
  -> Grammar.prepare -> States (LALR/IELR; PSLR later) -> TableBuilder
  -> Generator::Crystal -> .cr parser
```

### 5.1 New frontend modules

Suggested layout:

```text
src/lrama/crg/
  ast.cr          # typed AST for grammar, tokens, precedence, rules, actions
  lexer.cr        # .crg tokens, Crystal-aware action fence scanning
  parser.cr       # recursive-descent parser for .crg syntax
  types.cr        # Crystal type-expression parser/normalizer
  lower.cr        # AST -> Grammar IR + LexerSpec + rule metadata
  ebnf.cr         # EBNF desugaring and synthetic helper rules
```

The `.crg` frontend lowers to existing `Lrama::Grammar` nodes and
`Grammar::RuleBuilder`s. The existing `GrammarParser` remains untouched for `.y`
files; shared grammar construction helpers should be factored only where
needed.

### 5.2 Action binding metadata and code generation

The current `.y` generator translates `$n`/named references by string
substitution. `.crg` should avoid that path:

- Lowered rules carry binding metadata:

  ```crystal
  struct ActionBinding
    getter name : String
    getter slot : Int32
    getter type : String?        # Crystal type from rule/token annotation
    getter location_name : String? # for @name locations
  end
  ```

- Add an optional binding list on the lowered rule/action metadata (new field
  on `Grammar::Rule` or a native `CrgAction` attached to `RuleBuilder` and
  propagated to `Rule`).
- `Generator::Crystal#reduce_case` emits typed locals for all bindings, then
  emits the action body verbatim, then returns the action result.
- `.crg` actions do not need `$` reference parsing; `@span`/`@name` lower to
  `location`/binding locations in the emitted locals.
- Existing `.y` action translation remains unchanged, preserving parity tests
  and native boundaries.

### 5.3 Type system integration

- Generalize the native type parser added on this branch (`%type name : Type`)
  to support `::` qualified names, full nested generics, unions, and nullable
  types, returning a structured `CrystalType` string.
- Collect all token payload types and rule return types into the generated
  semantic union, omitting redundant primitives already in
  `Lrama::Runtime::Value`.
- Inferred casts use `.as(T)` for non-nullable and `.as?(T)` for nullable
  symbols; explicit `.crg` bindings have exact declared types and can use direct
  `.as(T)` where guaranteed.
- Generated typed `result` accessor is driven by the start rule return type.
- Type-parameterized rules perform type substitution during lowering; Crystal
  compiler checking follows generation.

### 5.4 Token/lexer IR and converters

- `LexerSpec` now stores structured token patterns alongside compatibility
  rules:

  ```crystal
  class LexerSpec::TokenPattern
    getter name : String?
    getter kind : Symbol        # :token | :skip | :layout
    getter pattern_source : String
    getter pattern : RegexAst
    getter literal : String?
    getter value_type : String?
    getter value_kind : ValueKind
    getter? keyword : Bool
    getter converter_param : String?
    getter converter_code : String?
    getter states : Array(String)
    getter priority : Int32     # declaration order in the lowered rule list
    getter line : Int32
  end
  ```

  Lexical relations are stored on `LexerSpec` as `lexical_precedences`
  (expanded per-pair edges with identity/length modes and operator/line),
  `lexical_ties`, `lexical_no_ties` and `symbol_sets`.

- Reuse `LexerBuilder`'s NFA -> DFA table generation for the default lexer;
  converters are emitted as generated helper code called from `build_token`.
- `keywords` emits keyword matching (case-sensitive/insensitive) referencing
  declared keyword terminals.
- For PSLR, the same token pattern objects feed:
  - pairwise NFA/DFA overlap analysis (identity and length conflicts),
  - lexical precedence/tie graph construction,
  - per-parser-state acceptable-token sets and scanner profiles,
  - state-profile DFA/table generation or masked scanning.

### 5.5 EBNF lowering

- EBNF expansion happens in `Crg::Lowerer` before `Grammar.prepare`.
- Synthetic helper rules are deterministic, e.g.
  `__ebnf_stmt_star`, `__ebnf_stmt_plus`, `__ebnf_group_1_option`.
- Each helper rule has generated bindings/actions constructing arrays, options,
  or tuples from child values. Helpers are cache-shared per `(symbol, operator)`.
- Helper rules are marked synthetic so reporters/diagrams can hide them like
  midrule actions.
- Precedence annotations and `@[inline]` remain attachable to user rules;
  generated EBNF helpers are non-inline by default unless explicitly marked.

### 5.6 CLI integration

- `.crg` files are auto-detected by extension; add an explicit
  `--crystal-grammar` flag for non-`.crg` paths.
- `Lrama::Command` dispatches to the `.crg` frontend, then uses the existing
  state/table/generator pipeline.
- Output class naming continues to default from the output filename; `grammar
  Name` is metadata/namespace for now (explicit override later).
- Diagnostics from `.crg` parsing/lowering carry `.crg` file/line/column spans.
- Generated Crystal includes comments mapping reductions back to `.crg`
  source lines.

### 5.7 PSLR path

- Phase 1-2 of `.crg` need not ship PSLR, but the token IR and generated lexer
  API must not block it:
  - runtime lexer may accept a parser-state/profile id or offer a
    `next_token(profile)` path in addition to `next_token`,
  - generated parser exposes state constants or acceptable-token profiles,
  - token patterns remain structured DFAs.
- When upstream PSLR is ported:

  1. Pin the vendor PSLR behavior/tests (state splitting for lexical
     inadequacies, tie/precedence rules, layout handling, fallback rows, LAC).
  2. Extend existing IELR `State`/`States` annotations with lexical conflict
     annotations.
  3. Generate per-state scanner profiles / bitmasked or specialized DFAs.
  4. Add `lr :pslr` and `.crg` lexical declarations lowering to the vendor
     semantics.
  5. Benchmark state count, code size, cold/warm scan speed, and parse speed
     against LALR/IELR.

---

## 6. Implementation plan

### Phase 0 — Documentation and decisions

**Deliverables**

- This design document merged/committed on the branch.
- Confirm open syntax decisions listed in §8 with the maintainer.

**Exit criteria**

- Agreement on syntax shape and Phase 1 scope.
- No runtime/codegen changes required.

### Phase 1 — `.crg` core frontend

**Scope**

- `grammar`, `start`, `locations`, `lr :lalr/:ielr`, `expect`.
- `tokens do`: skip/layout, named tokens with types and converter blocks,
  literal terminals auto-registered, keywords.
- `precedence do`: left/right/nonassoc/right ordering.
- `rule name : Type ... end` with alternatives.
- Named bindings `name: symbol`.
- Single-expression actions `=> expression`.
- `<<< ... >>>` fenced multi-statement actions.
- EBNF `?`, `*`, `+`, groups and built-in `separated_list` etc.
- `error` terminal productions.
- Basic locations `@span`, `@name`.
- `@[inline]`, `@[precedence(:x)]`.

**Implementation pieces**

1. `.crg` lexer with Crystal-aware action fence scanning.
2. `.crg` parser and AST nodes with source spans.
3. Crystal type-expression parser.
4. Lowerer to existing `Grammar` IR/`LexerSpec`.
5. EBNF desugaring with deterministic helper rules and type propagation.
6. Binding metadata on lowered rules and generator emission of typed locals.
7. CLI auto-detection/`--crystal-grammar`.
8. Converter blocks emitted in generated lexer `build_token`.

**Acceptance**

- Unit specs for `.crg` lexer/parser/type parser/lowerer.
- Golden lowering tests for small grammars.
- Generated parsers compile and execute in default and Logos lexer backends.
- Port the iCalendar example to `.crg` and match behavior/AST of the `.y`
  version where features overlap.
- Error recovery with `error` productions works on both backends.
- Existing `.y` full suite remains green.
- Crystal type errors inside actions are reported against generated lines with
  `.crg` source comments.

### Phase 2 — Advanced syntax and parity features

**Scope**

- `params do` (`common`, `parse`, `lex`), `hooks do`, `initial do`.
- Parameterized rules with inferred types and concrete annotations.
- `@[public]` rule/module composition basics and fallible `=>?` actions
  (optional reserved extensions).
- Better location API and position formatting.
- Synthetic-rule hiding in reports and diagrams (implemented).
- `fragment` regex definitions and lexer states/modes.

**Acceptance**

- Port/compare all existing `.y` sample features to `.crg` equivalents.
- Generated parser APIs match or improve existing `%param`/hooks/locations
  contracts.
- Reports/diagrams remain readable with synthetic EBNF helpers hidden.

### Phase 3 — PSLR/state-profile scanner foundation (implemented; upstream parity follow-ups in roadmap)

**Scope**

- Structured `TokenPattern` and pairwise lexical conflict analysis.
  (`TokenPattern` IR, `lex_prec`/`lex_tie`/`lex_no_tie`/`symbol_set`/layout
  lowering/validation, and pairwise identity/length conflict witnesses with
  precedence/tie/no-tie statuses are implemented.)
- `lex_prec`, `lex_tie`, `lex_no_tie`, layout/layout-token handling.
- State-aware scanner API and generated profile tables (implemented as manual
  `next_token(profile)`, accept-rule tables, generated `state_token_profile`
  lookups, profile-aware parser lookahead, `lr :pslr` lexical-inadequacy
  splitting with `PslrLexicalInadequacy` witness/split records, PSLR
  accepted-token profiles with reduce/tie/layout/error handling,
  `--report=pslr`/validation diagnostics with profile tokens, all-state late
  lookahead propagation, Definition 3.4.1 conflict-pair path compatibility, and
  PSLR profile-aware full-universe fallback with one-byte `YYUNDEF`, runtime
  `lex_prec` precedence selection, `--report=pslr` lexical tie candidates,
  scanner-accept rows/fallback tables and report metrics, named `YYLAYOUT*`
  layout tokens/profile injection, default-on PSLR LAC with canonical expected
  tokens, upstream-derived fixtures, and generated size/runtime benchmarks are
  implemented).
- Port/align with upstream PSLR annotations and splitting after vendor pin.

**Acceptance**

- PSLR lexical conflicts detected with witnesses and explicit resolution
  reports.
- State splitting eliminates cross-context token conflicts without LALR/IELR
  regressions.
- Benchmarks compare state count, binary size, startup/cold scan time, warm scan
  time, and parse throughput against LALR/IELR and against `.y`.
- Logos remains optional; default scanner uses our DFA/profile backend.

### Phase 4 — Performance, polish, runtime diagnostics and optional AST sugar

**Scope**

- Benchmark `.crg` vs `.y` codegen time and generated parser performance.
- Tune generated typed locals/lexer tables if measurements justify it.
- Codespan runtime diagnostic spans and rich rendering (implemented in
  `77f84d2`) plus layout-text accumulation for token actions (`e204811`).
- Documentation, examples, migration guide from `.y` to `.crg`:
  [crg-migration.md](crg-migration.md) and [minilang.crg](../examples/minilang.crg).
- Optional thin programmatic Crystal API / macro wrapper over the same IR.

**Acceptance**

- Documented benchmark results under `benchmarks/`.
- No regression outside measured/noise bounds on parser runtime and codegen.
- Complete user documentation and examples.
- Full gates: lint, full specs, integration matrices, sample builds, and
  PSLR/report checks when applicable.

### Phase 5 — Borrowed generator ideas (future roadmap)

Detailed tasks, first checks and exit criteria live in the ordered roadmap in
[docs/crystal-generator.md](crystal-generator.md).
Planned work, highest value first:

- **P0 diagnostics completion** (completed in `2d60d31`): coded/labeled
  action diagnostics, predicate lookahead spans, expected-token notes and
  Codespan configuration.
- **P1 Menhir recovery** (completed in `0b3dd2f`): `%on_error_reduce` /
  `on_error_reduce` declarations with priorities, table error fallback,
  ineffective-directive warnings and `--report=errors`/`list-errors`
  error-state paths with golden recovery traces.
- **P2 upstream PSLR parity** (partial in `5667cec`): path-dependent fallback
  profiles, summary/useless-`lex_prec`/state detail reports, layout trailing/EOF
  checks and fallback/layout-comment fixtures are done; remaining upstream
  conformance families and scanner-row compatibility alignment stay queued.
- **P3 Bison hooks**: Crystal runtime `%printer`/`%destructor` dispatch for typed
  values.
- **P4 LALRPOP ergonomics**: fallible `=>?` actions, richer conflict explanations
  and concise generated-code organization.
- **P5 ANTLR alternatives**: label-compatible alternative annotations plus
  opt-in visitor/listener generation.
- **P6 tree-sitter tooling**: explicit conflict declarations and a golden
  error-recovery corpus.
- **P7 grammar fuzzing**: deterministic sentence/error generation and minimized
  regression fixtures.
- **P8 Logos states/profiles**: multi-state generation and profile handling
  without removing the default DFA backend.
- **P9 compact tables**: optional Menhir-style table encoding/separate module,
  adopted only with measured size/compile/runtime wins.
- **P10 optional ASDL red-green AST**: port the `dsisnero/asdl`-style ASDL
  parser/checker, generate typed red views over interned lossless green syntax
  trees, default AST constructors/visitors and shared `.crg`/`.y` semantic
  schemas; opt-in/experimental, with MiniLang/Python.asdl round-trip and
  cross-syntax fixtures as acceptance.

**Acceptance**

- Each roadmap item has focused Red/Green specs or fixtures, documented syntax
  decisions and gate evidence; default `.y`/`.crg` parser behavior remains
  unchanged for opt-in features.

---

## 7. Non-goals for the first release

- Replacing the existing `.y` grammar syntax.
- Full scannerless parsing or complete PSLR algorithm before vendor semantics
  are pinned.
- Auto-generated AST visitors as the default (explicit typed actions first).
- Making Logos mandatory or replacing our DFA lexer.
- C backend output.

---

## 8. Open decisions to confirm before Phase 1 implementation

1. **Action fence spelling:** `<<< ... >>>` vs another non-Crystal fence
   (e.g., `%{ ... }%`, `<<[ ... ]>>`). Recommendation: `<<< ... >>>`.
2. **Literal terminal values:** default ignored, or `String` when bound?
   Recommendation: ignored unless bound; bound literal gives matched `String`.
3. **Keyword terminal payload:** `String` matched text vs `Nil`. Recommendation:
   `String` for consistency with literal tokens; if bound in actions users get
   the keyword text.
4. **`grammar Name` semantics:** metadata/namespace only vs generating a
   wrapper module/class. Recommendation: metadata now; class name from output
   filename until explicit setting lands.
5. **Action arrow:** `=>` vs `->`. Recommendation: `=>` (matches Ragel/LALRPOP
   and reads as match-to-result).
6. **Rule keyword:** `rule ... end` vs `def ... end`. Recommendation: `rule`
   (avoids confusion with generated parser methods while keeping Crystal
   `def`-like signatures).
7. **Type inference scope:** built-ins/EBNF inferred from child types, custom
   parameterized rules require annotations initially. Recommendation: yes.
8. **Token converter syntax:** `do |text| ... end` block vs a simpler value-kind
   keyword. Recommendation: block first; add convenience shorthands for
   `int`/`float`/`string` later.
9. **PSLR directive spelling in `.crg`:** `lex_prec`/`lex_tie`/`lex_no_tie`
   inside `tokens do` vs top-level blocks. Recommendation: inside `tokens do`
   to keep lexical rules co-located; align semantics with vendor PSLR names in
   docs.
10. **Location references:** `@span`/`@name` vs a `span` method/named local.
    Recommendation: `@span`/`@name` for Crystal-like instance-variable feel and
    parity with existing `@$`/`@n` mental model.
