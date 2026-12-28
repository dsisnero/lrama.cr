# Crystal generator branch — resume and plan

## Resume here

**Small-context resume:** start with [START_HERE](handoff/generator/START_HERE.md)
and only the active phase packet. C1-C6 are complete at their recorded native
scopes, including correction of mislabelled Logos oracle runs. Follow the
canonical queue rather than interpreting historical counts as acceptance.


- **Working branch:** `feat/crystal-generator-ergonomics`; shared correctness
  belongs to core per the [branch policy](branch-policy.md).
- **Pinned C6 comparator:** `c4155c4`; current main Command repairs at `80aa05a`
  are synchronized into this feature ([receipt](receipts/main-feature-sync/README.md)).
- **Review baseline:** `2955fdc` (latest implementation commit `5667cec`); subsequent correctness work is recorded below and in the linked phase plan.
- **Preserved old work:** `stash@{0}` — `On main: wip: command-io contracts + ical example + generator token_name fix` (the iCalendar `.y` example was converted to [examples/ical.crg](../examples/ical.crg))
- **Design/research:** [crystal-grammar.md](crystal-grammar.md); [migration guide](crg-migration.md)
- **Correctness authority:** the paper definitions plus independent executable
  conformance; vendor/Bison implementations are pinned comparison targets, not
  automatic oracles. [Verified branches, LAC differences and native gaps](pslr-verification.md).
- **Reference papers:** [papers/README.md](papers/README.md) (local PDFs + section map)
- **Implementation:** `src/lrama/crg/{ast,lexer,parser,lowerer,synthetic}.cr`, `src/lrama/lexical_conflicts.cr`, `src/lrama/scanner_accepts.cr`, `src/lrama/state.cr`, `src/lrama/states.cr`, `src/lrama/table_builder.cr`, `src/lrama/generator/templates/parser.ecr`
- **Fixtures/benchmarks/examples:** `spec/fixtures/pslr/*.crg`, `spec/integration/pslr_fixtures.sh`, `scripts/benchmarks/{pslr_generated,crg_vs_y}.{cr,sh}`, [PSLR results](../benchmarks/pslr_generated.md), [crg/y results](../benchmarks/crg_vs_y.md), [MiniLang](../examples/minilang.crg), [iCalendar](../examples/ical.crg)
- **Current focus:** C6 supported compatibility/performance qualification is complete.
  [Supported matrix](generator-qualification.md) and [live receipts](receipts/product-qualification/README.md)
  distinguish supported passes, explicit rejections and unprofiled fallback controls.
  User-authorized [E1 result ergonomics](handoff/generator/E1.md) is complete;
  [API guide](parse-results.md).
  [Native literal contract](native-code-literals.md).
  [Findings, Red contracts and exit criteria](generator-correctness.md).
- **Ordered Next up:** follow the canonical plan for ergonomics API review against core.
- **Ease-of-use additions:** E1 is complete after correctness acceptance.
  Visitors, ASDL, module composition and other optional roadmap items are not the
  active queue. Preserve existing `.y` behavior and explicit experimental boundaries.
- **Execution:** run Crystal gates sequentially to avoid shared `.crystal-cache`
  races; `temp/` and `.crystal-cache/` are ignored. Preserve the shared inventory
  store: it differs from the synchronized export. Use a real isolated branch store.
  [Current inventory evidence](receipts/main-feature-sync/README.md).

Start a resumed session with:

```bash
git switch feat/crystal-idiomatic-generator
git status
crystal spec spec/crg_grammar_spec.cr
make spec-crg # includes C1 token-profile and C2 error-reduction matrices
make lint && make test
make spec-logos
bash spec/integration/crystal_generator_features.sh
```

Latest C2 qualification (2026-12-26): lint **259 files**, default and Logos
**1,731 specs each**, `make spec-crg` (C1 token-profile control, 100-configuration
C2 error-reduction matrix and pure-LAC control), generated lexer/type,
parameterized and CLI lifecycle checks, and the seven iCalendar specs pass. Fresh
branch inventory passes 1,982 rows with 17 known warnings; the shared stashed-work
ledger remains untouched. [C2 receipts](receipts/error-reduction-correctness/README.md)
and [C1 receipts](receipts/token-profile-correctness/README.md).
[Vendor/paper verification](pslr-verification.md) distinguishes our full-paper
PSLR target from the vendor's tested no-LAC subset. C5 intake/model repairs are
complete; C6 records corrected frontend execution and scoped final acceptance.

Recorded gates at the review baseline (2026-12-25; not correctness acceptance):
Independent review reran lint (251 files) and all 1,731 specs successfully, then
reproduced all four defects with additional generation/runtime probes. Other
integration/benchmark results below are historical until rerun for a repair.
- full specs: **1,731 examples, 0 failures**
- lint: **251 files, 0 failures**
- `make spec-crg`: passes across default and Logos backends plus `pslr_fixtures.sh` upstream fixture scenarios (stateful grammar/profile scanning on default backend, Logos profile fallback, parser-state profiles, profile-aware lookahead, `lr :pslr` profiles/path compatibility/fallback row/runtime precedence/scanner-accept rows/LAC generated parse and expected-token correction, named layout tokens, path-dependent fallback profiles and template/shift/mixed/layout/action/fallback-profile fixtures, heredoc actions and safe repair flags)
- `make spec-logos`: default/Logos lexer specs and `logos_generated_lexer.sh` pass
- `spec/integration/crystal_generator_features.sh`: passes default/Logos lexer error tokens and native types
- `spec/integration/cli_lifecycle.sh`: 55 options/lifecycle, 15 boundaries, 17 CLI outcomes, 10 CLI boundaries match
- `spec/integration/analysis_reports.sh`: 294 report/trace observations and 50 CLI workflows match
- `spec/integration/parameterized_contracts.sh`: passes across both frontends/backends
- `scripts/benchmarks/pslr_generated.sh`: records generation/size metrics on mixed-context/arithmetic grammars and three release arithmetic parse rounds; results in `benchmarks/pslr_generated.md`
- `scripts/benchmarks/crg_vs_y.sh`: records `.crg` vs `.y` LALR/IELR generation metrics and default/Logos/stateful runtime rounds; results in `benchmarks/crg_vs_y.md`
- MiniLang example regenerates and executes (`examples/minilang.crg` + input prints `18`, `4`, `result=4`)
- iCalendar `.crg` example (`spec/ical_example_spec.cr`, 7 examples) passes typed AST/locations/params/hooks/recovery/repair/precedence checks

## Branch goal

Make the Crystal parser generator correct and compatible first. Ease of use,
idiomatic APIs and optimization follow only after correctness is established.
Keep `main` available as the vendor/parity baseline. The `%`/`$1`-heavy `.y`
frontend stays supported; the Crystal-native `.crg` frontend lowers into the
existing `Grammar`, `States`, `TableBuilder`, and `Generator::Crystal` pipeline.

## Completed commits

| Commit | Summary |
|---|---|
| `c76c323` | Readable token names, inferred semantic casts (`.as?` for nullable), `Parser#result`, lexer regex/literal delimiter fix, `parse_float` precision fix |
| `f4f8b8f` | Opt-in `lexer.error_token` lexer errors, native Crystal type declarations (`%type name : Array(T)`), typed result accessor, `%define native.require` |
| `36d5400` | Research and design doc for `.crg` syntax and phased plan |
| `0d60f35` | `.crg` Phase 1 core frontend: lexer/parser/lowerer, tokens/converters/keywords, precedence, params/hooks/initial, rules/bindings/EBNF/combinators/fences/locations/error, CLI `.crg` detection, specs + `make spec-crg` |
| `8bca584` | Parameterized user rules with cached concrete instantiation, `@[inline]` through existing inline expansion with numeric-reference shifting, location rewriting inside string interpolation |
| `d3e390d` | Generic type parameters (`rule wrap<T>(item : T) : Array(T)`) + regex fragments (`fragment NAME = /.../`, `{NAME}`) |
| `c808767` | Lexer `state NAME` declarations, `in: STATE` filters, converter-driven `self.begin(STATE_NAME)`, method-call-aware converter scanning |
| `c765832` | Structured `LexerSpec::TokenPattern` IR, `layout` kind, `symbol_set`, `lex_prec`/`lex_tie`/`lex_no_tie` parsing/lowering, precedence validation and cycle/contradiction diagnostics |
| `c4643e8` | `LexicalConflictAnalyzer` over `TokenPattern` IR: per-pattern DFAs, paired product witness search for identity/length conflicts, shared-state filtering, skip/layout exclusion, and `lex_prec`/`lex_tie`/`lex_no_tie` resolution |
| `56c1650` | `Runtime::TokenProfile`, all accepting rules per DFA state, generated `next_token(profile)` scanning on default lexer (skip/layout always allowed), Logos explicit unsupported-profile fallback |
| `5da7277` | Per-state shift-action token profiles in `TableBuilder`/`Tables`, emitted `STATE_TOKEN_PROFILES`, and generated `state_token_profile(state)` lookup |
| `fc9970b` | Profile-aware parser lookahead via `Runtime::Lexer#next_token_for`, `ParserCore#state_profile_for`, generated lexer fallback scanning, and custom-lexer/Logos compatibility |
| `44ee33e` | `lr :pslr`, lexical-inadequacy acceptance annotations over IELR propagation/splitting, `PslrLexicalInadequacy` witness/split reports, and CLI/Logos PSLR parser integration |
| `494e1bc` | PSLR accepted-token state profiles (shifts + reduce lookaheads + default-reduction item fallback - nonassoc errors + YYLAYOUT ties), keeping LALR/IELR shift-only profiles unchanged |
| `cdcf757` | `Reporter::Pslr` / explicit `--report=pslr` with lexicon inadequacy descriptions, unresolved inherent-conflict validation errors, and unchanged default reports/help/`--report=all` snapshots |
| `d20bb92` | PSLR all-state late lookahead propagation and conflict-pair match-set compatibility (Definition 3.4.1 empty-side merging, per-origin propagated acceptance annotations) |
| `c1270c1` | PslrLexicalInadequacy accepted profile-token diagnostics; generated `YYUNDEF`; PSLR `next_token_for` full-universe longest-match fallback and one-byte character-token fallback |
| `4e0a76c` | PSLR runtime rule-pair identity/length precedence tables (`lex_prec` shortest/right-token/identity winners), lexically resolved fallback scanning, and one-sided lexical tie candidates with tie/no_tie suppression and `--report=pslr` output |
| `05f2a0b` | PSLR LAC: purely syntactic exploratory lookahead correction and canonical expected tokens, enabled by default for `lr :pslr` (opt-in `%define parse.lac full` for LALR/IELR), with runtime/table specs and generated default/Logos integration |
| `0f803c4` | PSLR scanner-accept rows and metrics: `ScannerAccepts` per-parser-state/fallback rows over the lexer FSA with complete conflict-profile resolution, tie/layout/skip rows, conflict records, `--report=pslr` metrics, generated row tables and state-id token profiles |
| `a3ae8db` | PSLR fixtures, named `YYLAYOUT*` layout tokens (profile injection, discard, rule rejection, conflict analysis), self shortest/cyclic precedence fallback semantics, unresolved scanner-conflict validation, upstream fixture suite and generated size/runtime benchmarks |
| `c265a39` | `.crg` polish: deduplicated action casts, rule-line source comments, heredoc-aware action/converter/reference scanners, synthetic-helper hiding in reports/diagrams, safe repair fallback for nonprimitive typed tokens, MiniLang example, migration guide and `.crg` vs `.y` benchmarks |
| `5d3b5ed` | iCalendar `.crg` conversion: `error_token NAME => expr` declarations, per-alternative `@[precedence(:name)]`, input fixtures, generated parser and converted iCalendar example spec |
| `cd4ad7e` | `.crg` automatic runtime require: generated parsers require runtime by default using a CLI-relative path (or `lrama/runtime` directly), with `native.require` override; removed manual runtime requires from `.crg` examples/fixtures |
| `e204811` | Layout-text accumulation: generated lexers expose `layout_text`/`layout_length` for the next token converter/action across normal, profile and fallback scans |
| `77f84d2` | Codespan runtime diagnostics: token byte ranges, generated lexer `diagnostic_source`, primary labels for syntax/recovery errors, `render_diagnostics`/`emit_diagnostics`, MiniLang snippet rendering and regenerated example parsers |
| `2d60d31` | Action diagnostics and predicate spans: `report_error`/`add_diagnostic` with code/label/notes/spans, predicate lookahead labels, expected-token notes, Codespan config pass-through, reserved parse-param names and generated-action integration coverage |
| `0b3dd2f` | Menhir-style recovery: `.y` `%on_error_reduce` and `.crg` `on_error_reduce` directives with group priority, state/table fallback selection, ineffective-directive warnings, `--report=errors`/`list-errors` reachable-error inputs, and generated recovery traces |
| `5667cec` | PSLR parity slice: path-dependent fallback profile tables and generated fallback scanning, summary/useless-`lex_prec`/per-state `--report=pslr` details, fallback-profile and layout-comments fixtures plus layout EOF/trailing-text checks |

## Current `.crg` capabilities

- `grammar Name ... end`, `require`, `prologue <<< ... >>>`, `epilogue <<< ... >>>`,
  `start`, `locations`, `lr :lalr`/`:ielr`/`:pslr`, `expect`. PSLR computes
  lexical-conflict acceptance annotations, splits lookahead-dependent states,
  records `PslrLexicalInadequacy` entries with conflict witness/resolution and
  split-state ids, and expands PSLR `state_token_profile` values to accepted
  actions (selected shifts, reduce/item lookaheads with default-reduction
  fallback, nonassoc error removal, `YYLAYOUT*` terminals, transitive tie
  groups); LALR/IELR profiles stay shift-only. `--report=pslr` (explicit
  opt-in, excluded from `--report=all` to preserve existing snapshots) renders
  each `pslr_lexical_inadequacies` entry with state, kind, tokens, witness,
  resolution and split-state ids; unresolved inherent conflicts are logged as
  errors through `States#validate!` and raise `States::ConflictError`. PSLR
  recomputes lookaheads for all states (including consistent/default-reduction
  states) so late lookaheads survive downstream shift/goto paths, and lexical
  conflict compatibility compares accepted match selections per conflict
  origin using Definition 3.4.1 empty-side compatibility with propagated
  acceptance annotations. `PslrLexicalInadequacy` diagnostics include the
  state's accepted profile tokens and tie/no-tie/resolution details. PSLR
  profile-aware `next_token_for` falls back to a full-universe scan when no
  acceptable token matches, then to a one-byte `YYUNDEF` character token;
  generated PSLR lexers apply rule-pair `lex_prec` identity/length precedence
  matrices during profile/fallback scanning, and `--report=pslr` renders
  one-sided lexical tie candidates suppressed by `lex_tie`/`lex_no_tie`.
  `Lrama::ScannerAccepts` tabulates per-parser-state rows over each lexer-state
  FSA using complete conflict-profile resolution (tie-expanded profiles,
  layout/skip rows, unresolved conflict records) plus a deterministic fallback
  row (declaration order when complete conflicts remain); `States` and
  `TableBuilder` expose the rows, generated PSLR lexers emit
  `SCANNER_ACCEPTS`/`FALLBACK_SCANNER_ACCEPTS` and receive parser state ids in
  `Runtime::TokenProfile` to prefer row selections where pairwise matrices are
  insufficient, and `--report=pslr` appends `PSLR Scanner Metrics` (profiles,
  FSA/accepting columns, cell counts, complete conflicts and split cores/states).
  Token declarations whose names start with `YYLAYOUT` are auto-detected as
  named layout tokens: they are injected into every PSLR profile, appear as
  layout entries in scanner accepts rows, are discarded by generated lexers,
  participate in conflict analysis/precedence, and are rejected in grammar
  rules. Lexical tie expansion happens before layout injection, self
  shortest/longest length precedence and cyclic identity declarations are
  retained for fallback declaration-order selection, and unresolved scanner
  conflicts (including layout comments) fail `States#validate!`.
  `lr :pslr` enables parser-side LAC by default: each newly fetched lookahead
  gets a purely syntactic exploratory parse over a copied state stack (shift or
  accept succeeds, explicit error actions fail, and reductions/gotos perform no
  semantic actions or hooks), so delayed errors from default reductions,
  merged-state lookaheads, and nonassoc error actions are rejected at the
  original state and expected-token diagnostics probe every grammar token
  including EOF. LALR/IELR keep LAC off unless `%define parse.lac full` is set;
  `.crg` has no explicit LAC define syntax yet. LALR/IELR scan paths and Logos
  behavior stay unchanged.
- `tokens do`: regex/literal patterns, `skip`/`layout`, typed tokens, converter
  `do |text| ... end` blocks, keywords (case-sensitive/case-insensitive),
  `fragment NAME = /.../` with later `{NAME}` references, `state NAME`,
  `in: STATE` filters, `symbol_set NAME = ...`, and PSLR lexical declarations
  `lex_prec LEFT OP RIGHT` (`<~`, `<-`, `-~`, `<<`, `-<`, `<s`, `-s`),
  `lex_tie`, `lex_no_tie` with `yyall` and set expansion/validation. Lowering
  produces structured `TokenPattern` metadata plus lexical precedence/tie IR on
  `LexerSpec`. `Lrama::LexicalConflictAnalyzer` finds pairwise identity/length
  conflicts with witnesses over shared lexer states (excluding unnamed
  skip/layout patterns while including named `YYLAYOUT*` tokens) and records
  precedence/tie/no-tie resolution. Default generated
  lexers expose profile-aware `next_token(profile)` using
  `Lrama::Runtime::TokenProfile` (skip/layout always active, longest-match and
  source-order among accepted token rules); Logos raises an explicit
  unsupported-profile error while keeping its INITIAL-only fallback. Generated
  parsers expose `state_token_profile(state : Int32)` from sorted shift-action
  tables (`STATE_TOKEN_PROFILES`) with bounds-checked unknown-state errors, and
  only PSLR parser lookahead automatically uses
  `next_token_for(state_profile_for(current_state))`, with plain `next_token`
  fallback for empty profiles, profile misses, custom lexers and Logos.
  LALR/IELR use ordinary scanning; their shift-only profiles remain public
  metadata for explicit scans and are not automatic lexer filters.
- `precedence do`: `left`/`right`/`nonassoc`/`precedence`, plus named levels such
  as `precedence :unary`.
- `params do` (`common`/`parse`/`lex`), `hooks do` (all five hooks), `initial do`.
- `rule name ... : ReturnType ... end`, named bindings `name: symbol`,
  `@[inline]`, `@[public]` (parsed; no module effect yet), `@[precedence(:name)]`.
- EBNF `?`, `*`, `+`, groups, `separated_list`, `separated_nonempty_list`,
  `option`, `preceded`, `terminated`, `delimited`.
- Single-line `=> expression` actions and `<<< ... >>>` multi-statement fences;
  actions compile through typed `$n` preludes and support `@span`/`@name`
  locations, including inside Crystal string interpolation.
- Parameterized rules, recursive parameterized instantiations, generic type
  parameters with explicit parameter type annotations, and inline rule expansion.
- `error` terminal productions lower to existing recovery; primitive typed tokens
  get safe default repair values; nonprimitive typed tokens without repair
  values are reported unsafe via generated `repair_supported?` and skipped
  during repair insertion instead of inserting `nil`; diagnostics/status
  available on parser.
- Lexer `layout` rules accumulate matched text in `layout_text`/`layout_length`
  for the next token action. Syntax/recovery diagnostics carry primary Codespan
  labels in source byte ranges and render rich snippets via
  `parser.render_diagnostics(file_name)` or `parser.emit_diagnostics(io, file_name)`.
- Generated actions emit rule source-line comments, avoid redundant binding
  casts, and scan heredocs in fenced actions, converter `do` blocks, reference
  extraction and location rewriting. Synthetic `crg_*` helpers are hidden from
  grammar/rules/states reports and linked diagrams. Generated `result` typed
  from the start rule; `.crg` CLI detection by extension; stateful lexers on
  the default DFA backend; Logos remains `INITIAL`-only. See the
  [MiniLang example](../examples/minilang.crg) and
  [migration guide](crg-migration.md).

## Known gaps / limitations

1. **PSLR parser completeness not complete**: `lr :pslr` splits lexical
   inadequacies with all-state late lookahead propagation, Definition 3.4.1
   empty-side conflict-pair match compatibility, witness/profile reports via
   `--report=pslr`, validation errors for unresolved inherent conflicts,
   profile-aware fallback with one-byte `YYUNDEF` (§3.5.1), runtime
   `lex_prec` precedence selection, tie-candidate diagnostics, and
   scanner-accept row/fallback tables with `--report=pslr` scanner/profile/split
   metrics, named `YYLAYOUT*` layout-token profile injection/discard/conflict
   handling, and upstream fixture comparisons under `spec/fixtures/pslr` with
   generated size/runtime benchmarks. At this historical checkpoint, compatibility
   compared per-origin witnesses rather than complete scanner-prefix products.
   C5 supersedes that model with paired LR(1) paths and complete scanner-prefix
   comparisons; see [current conformance scope](pslr-conformance.md).
   LAC (§3.5.2) is implemented for `lr :pslr` by default (and opt-in via
   `%define parse.lac full` for LALR/IELR); exploratory correction is skipped
   while error-recovery status is active so synthetic repair tokens retain
   existing recovery behavior, and `.crg` has no explicit LAC define syntax.
   Unnamed `.crg layout`/skip patterns remain skip rules rather than named
   grammar tokens; named `YYLAYOUT*` token declarations are auto-detected and
   rejected in grammar rules. Logos generated lexers reject direct profile
   requests and use plain `next_token` fallback for parser lookahead.
2. **Type inference limits**: generic type params need explicit `item : T`
   annotations; no unification for composite annotations; parameterized inline
   rules are rejected; type-parameterized closures/higher-order args unsupported.
3. **Error repair declarations**: automatic primitive repair values,
   `error_token NAME => expression` declarations and safe skipping of
   nonprimitive typed tokens without values are implemented.
4. **Crystal scanner limits**: action/converter scanners handle strings, chars,
   comments, interpolation/nested `#{}` and heredocs; more exotic Crystal syntax
   inside actions is not fully lexed yet. `@[inline]` locations use the parent
   span rather than an inline-rule span.
5. **Reports/diagrams**: synthetic EBNF/instantiation helpers are hidden from
   grammar/rules/states reports and diagrams; generated reduce comments carry
   rule source line numbers but not full file/column mapping. Redundant action
   casts are deduplicated in generated output.
6. **Annotations/CLI**: `@[public]` has no module composition yet and `=>?`
   fallible actions remain reserved syntax; no explicit `--crystal-grammar` flag
   (extension detection only; adding it changes CLI lifecycle snapshot
   fixtures). Logos generated lexers reject non-INITIAL states.
7. **Docs/examples**: committed [MiniLang](../examples/minilang.crg) and
   converted [iCalendar](../examples/ical.crg) `.crg` examples plus
   [migration guide](crg-migration.md).

## Implementation history and remaining PSLR scope

The active order and acceptance blockers are in [the correctness plan](generator-correctness.md).
The completed slices below are history, not evidence that the feature combinations
are correct. C5 core conformance and C6 supported-product qualification are now
complete; extensions outside those recorded boundaries remain unproved.

### PSLR lexical foundation (historical partial checkpoint)

Align with upstream Lrama's experimental PSLR branch (do not implement the
simplified bitmask sketch blindly; PSLR is pseudo-scannerless with identity/length
lexical conflicts, precedence/tie closure, layout tokens, fallback rows, LAC,
and IELR-style state splitting).

Completed in `c765832`:
- **Token-pattern IR**: structured `LexerSpec::TokenPattern` metadata (regex
  AST/literal, priority, payload type/converter, skip/layout kinds, states) with
  compatibility `Rule` views; `.crg` tokens/skip/layout/fragments/states lower
  into it.
- **Lexical declarations**: `symbol_set`, `lex_prec` (all seven vendor
  operators), `lex_tie`, `lex_no_tie`, and `layout` parse/lower/validate;
  precedence operands expand across sets/`yyall`, contradictory length modes and
  identity/right-wins cycles report both declarations and source locations.

Completed in `c4643e8`:
- **Lexical conflict analysis**: `LexerBuilder.pattern_dfa` builds standalone
  pattern DFAs and `Lrama::LexicalConflictAnalyzer#analyze` returns pairwise
  `LexicalConflict` records (`:identity`/`:length`, left/right tokens, witness,
  matched lengths, shared states) for tokens active in a common lexer state.
  Skip/layout patterns are excluded; `lex_prec` resolves identity/length modes,
  while `lex_tie`/`lex_no_tie` record `:tied`/`:no_tie`; otherwise
  `:unresolved`. Specs cover `>` vs `>>`, case-insensitive keyword `IF` vs
  `[a-z]+`, longest/shortest/right-wins precedence, ties/no-ties, and state
  filtering.

Completed in `56c1650`:
- **Scanner profiles**: `Lrama::Runtime::TokenProfile` normalizes accepted token
  symbols; `LexerBuilder::Tables#accept_rules` records every accepting rule per
  DFA state and generated default lexers emit `YYLEX_ACCEPT_RULES` and
  `next_token(profile)` scanning. Existing `next_token` keeps its fast path;
  skip/layout rules remain active under profiles; Logos `next_token(profile)`
  raises an explicit unsupported error while `next_token` keeps its INITIAL-only
  fallback. Generated specs select `>` vs `>>` by profile on the default lexer.

Completed in `5da7277`:
- **Parser-state token profiles**: `TableBuilder#state_token_profiles` computes
  sorted shift-action terminal numbers per parser state, carried through
  `Generator::Crystal::Tables`; generated parsers emit `STATE_TOKEN_PROFILES`
  and `state_token_profile(state : Int32) : Lrama::Runtime::TokenProfile` with
  bounds-checked unknown-state errors. Unit specs match profiles against packed
  table shift actions for every state; integration checks `>`/`>>` ambiguity,
  state lookup, unchanged LALR/Logos parse output, and invalid states.

Completed in `fc9970b`:
- **Profile-aware parser lookahead**: `Runtime::Lexer#next_token_for(profile)`
  defaults to `next_token`; `ParserCore#state_profile_for` uses generated
  current-state profiles to fetch lookahead through `next_token_for`, with
  plain `next_token` fallback for empty profiles, lexer profile misses,
  custom lexers, and Logos. Default generated lexers implement fallback
  scanning with index/location rollback. Integration proves `<>>` parses as
  `>` `>` through state profiles, `>>` still parses as RSHIFT, manual lexers
  work, and Logos parser output stays unchanged.

Completed in `44ee33e`:
- **PSLR lexical inadequacy analysis and state splitting**: `lr :pslr` sets
  `lr.type=pslr` and routes `Command` through `States#compute_pslr`. Lexical
  conflicts from `LexicalConflictAnalyzer` manifest lookahead-dependent
  acceptance annotations (including consistent-state reduce lookaheads),
  propagate through existing IELR annotations, and compare exact dominant
  acceptance across contexts. Split merged states report
  `PslrLexicalInadequacy` entries with conflict kind/witness/resolution and
  `split_state_ids`; inherent conflicts remain recorded with
  `resolved_by_split? == false`. Specs cover merged reduce-lookahead splitting
  (`ANGLE` vs `RSHIFT`), inherent unresolved conflicts, and `lr :pslr`
  generated parser execution on default and Logos backends.

Completed in `494e1bc`:
- **Reduce-lookahead profile expansion**: `State#acceptable_reduce_lookahead`
  resolves selected lookaheads, item-lookahead fallback for default reductions,
  and empty-rule follow sets. PSLR `TableBuilder#state_token_profiles` now
  unions selected shifts and reduce lookaheads, removes nonassoc error tokens,
  injects `YYLAYOUT*` terminals, and expands transitive `lex_tie` groups; split
  `x -> A` states expose `[ANGLE]` / `[RSHIFT]` profiles. LALR/IELR profiles and
  tables remain shift-only/unchanged; generated PSLR parse output and Logos
  fallback remain unchanged.

Completed in `cdcf757`:
- **PSLR inadequacy reports and diagnostics**: `Reporter::Pslr` (option
  `--report=pslr`, explicit opt-in; excluded from `--report=all` and help
  snapshots) renders state, conflict kind/tokens/witness/resolution and split
  state ids from `States#pslr_lexical_inadequacies`.
  `States#validate!` logs `error: unresolved PSLR lexical conflict: ...` for
  unresolved inherent conflicts (`PslrLexicalInadequacy#unresolved?`) and
  raises `States::ConflictError`; split-resolved conflicts validate cleanly.
  Specs cover reporting, gating, option parsing and validation; existing CLI
  and analysis-report snapshots remain unchanged.

Completed in `d20bb92`:
- **Full pseudo-scanner path compatibility**: PSLR always recomputes all-state
  lookaheads after splitting so consistent/default-reduction states retain late
  lookaheads and profiles include downstream acceptable tokens. Lexical
  conflict bindings map analyzer pairs to grammar symbols, annotate shift and
  lookahead-dependent acceptance per token, propagate lexical annotations
  through predecessor paths (including always contributions), and compare
  contexts per conflict origin/witness using Definition 3.4.1 empty-side
  compatibility and accepted match selection (Theorem 3.4.2 merge-stability).
  Specs cover late lookahead propagation, empty-side compatibility merging
  (2 instead of 3 isocores), and downstream branch-only splitting.

Completed in `c1270c1`:
- **PSLR scanner profile diagnostics, fallback rows and one-character
  fallback**: `PslrLexicalInadequacy` now stores sorted accepted
  `profile_tokens` and renders them with conflict resolution details
  (`resolved/tied/no_tie/unresolved`) in `--report=pslr` and validation.
  Generated parsers emit `YYUNDEF`; PSLR profile-aware `next_token_for` falls
  back to full-universe longest-match scanning after a profile miss and then to
  a one-byte `YYUNDEF` character token when no token matches (§3.5.1). Specs
  cover tied/no-tie profile diagnostics and generated fallback consumption;
  LALR/IELR/Logos fallback behavior stays unchanged.

Completed in `4e0a76c`:
- **PSLR runtime lexical precedence and tie candidates**: generated PSLR lexers
  emit rule-pair identity/length precedence matrices from `lex_prec` and apply
  shortest, right-token, and identity precedence winners during profile and
  fallback scanning; LALR/IELR scan paths remain unchanged. `States` computes
  one-sided lexical tie candidates from `LexicalConflictAnalyzer`, suppresses
  them for `lex_tie`/`lex_no_tie` operands (including sets/`yyall`), and
  `Reporter::Pslr` renders `Lexical Tie Candidates`. Specs/integration cover
  shortest/right-wins/identity runtime selection, fallback precedence, and
  tie/no-tie candidate diagnostics.

Completed in `05f2a0b`:
- **PSLR lookahead correction (LAC)**: `ParserCore#lookahead_correction?` is
  off by default and enabled by generated `LAC_ENABLED` for `lr :pslr` (plus
  explicit `%define parse.lac full` opt-in for LALR/IELR; no new `.crg` syntax).
  Newly fetched lookaheads are validated by a purely syntactic exploratory
  parse on a reusable copy of the state stack: shift/accept succeeds, explicit
  error actions fail, and reductions/gotos run without semantic actions or
  hooks. Expected-token diagnostics probe every grammar token including EOF;
  LAC skips correction while error-recovery status is active so synthetic
  repair tokens keep existing recovery behavior. Specs cover default-reduction
  rejection, merged-state lookahead reduction prevention, nonassoc explicit
  error actions, canonical expected lists, and generated PSLR/LALR/define
  rendering; integration covers generated default/Logos PSLR parsing and
  expected-token diagnostics.

Completed in `0f803c4`:
- **PSLR scanner-accept rows and metrics**: `Lrama::ScannerAccepts` builds
  per-parser-state rows over each lexer-state FSA with complete conflict-profile
  resolution, tie-expanded profiles, layout/skip rows, unresolved conflict
  records, and a fallback row that uses traditional declaration order for
  unresolved complete conflicts. `PslrTokenProfiles` centralizes profile
  computation; `States`, `TableBuilder` and generated `Tables` expose rows;
  generated PSLR lexers emit `SCANNER_ACCEPTS`/`FALLBACK_SCANNER_ACCEPTS` and
  `Runtime::TokenProfile` carries parser `state_id` so row selections take
  precedence where pairwise precedence matrices are insufficient. `--report=pslr`
  appends `PSLR Scanner Metrics` with profile, FSA/accepting-column, cell-kind,
  complete-conflict and split-core/state counts. Specs cover one-sided split
  rows, multiple witnesses, tied tokens, layout/skip rows, unresolved complete
  conflicts and declaration-order fallback; integration covers generated
  fallback-row selection.

Completed in `a3ae8db`:
- **PSLR fixtures, named layout tokens and benchmarks**: `.crg` token
  declarations starting with `YYLAYOUT` lower to named `:layout` patterns,
  appear in generated lexer skip/discard paths and scanner-accept layout rows,
  are injected into every PSLR profile after tie closure, participate in
  conflict analysis/precedence, and are rejected in grammar rules. Self
  shortest/longest length precedence and cyclic identity declarations are
  retained for fallback declaration-order resolution, and unresolved complete
  scanner conflicts now fail `States#validate!` with scanner-conflict details.
  Six upstream-derived `.crg` fixtures cover template argument lists, shift
  chains, mixed contexts, layout comments, token actions and fallback
  precedence, with generated-parser integration expectations from upstream
  `integration_spec`. `scripts/benchmarks/pslr_generated.sh` records generated
  state/table/profile/row/source-size metrics and release arithmetic parse
  timings; observed results are in
  [benchmarks/pslr_generated.md](../benchmarks/pslr_generated.md).

Completed in `c265a39`:
- **Remaining `.crg` polish, performance and acceptance**: action prelude casts
  are emitted once; generated reduce branches carry source line comments;
  heredocs are scanned in fenced actions, converter do-blocks, reference
  extraction and location rewriting; synthetic `crg_*` helpers are hidden from
  reports/diagrams; nonprimitive typed tokens without repair values are skipped
  during repair insertion via generated `repair_supported?`. Added the
  MiniLang `.crg` example, [migration guide](crg-migration.md), and `.crg` vs
  `.y` generation/runtime benchmarks across LALR/IELR, default/Logos and
  stateful `.crg` lexer mode. Specs/integration cover casts, line comments,
  heredoc actions, synthetic hiding, repair flags and the example.

Completed in `77f84d2`:
- **Codespan runtime diagnostics**: `Runtime::Token`/`TypedToken` carry optional
  `byte_start`/`byte_end`; generated lexers expose `diagnostic_source` and fill
  ranges for normal, error, fallback undef and EOF tokens even without
  `%locations`. `ParserCore` captures the source, attaches primary Codespan
  labels to syntax/recovery diagnostics (falling back to runtime
  location-to-byte mapping for custom lexers), and adds
  `render_diagnostics`/`emit_diagnostics`. MiniLang renders snippets through
  Codespan; runtime, iCalendar and generated-parser integration cover spans and
  rich rendering.

Completed in `e204811`:
- **Layout-text accumulation**: generated lexers emit `YYLEX_LAYOUT`, clear
  `layout_text` per token, and append layout-rule text across normal, profile
  and PSLR fallback paths so converters/actions can use `layout_text` and
  `layout_length`.

Completed in `cd4ad7e`:
- **Automatic `.crg` runtime require**: `.crg` grammars always emit the runtime
  require by default (CLI resolves the path relative to the output file;
  direct generation uses `lrama/runtime`), with `native.require` override or
  disable support. Removed manual runtime requires from `.crg` examples,
  PSLR fixtures and integration grammars; added regression coverage.

Completed in `5d3b5ed`:
- **iCalendar `.crg` conversion**: ported the stashed RFC 5545 `.y` iCalendar
  example to [examples/ical.crg](../examples/ical.crg) with its input fixtures,
  generated parser and converted 7-example spec. Added `.crg` `error_token
  NAME => expression` declarations, per-alternative `@[precedence(:name)]`
  annotations (X-LRAMA-EXPR unary minus), parameterized rules without
  inline-parameterized sugar, and preserved typed AST/locations/params/hooks/
  recovery/arithmetic tests. The malformed fixture's content line begins with a
  non-identifier token so profile-aware lexing exercises error-production
  recovery while retaining the original recovery assertions.

## Deferred additions and prior roadmap

This is the prior roadmap, not the active queue. C1-C6 are complete within their
recorded scopes. The [2026-12-28 review](research/grammar-design-review-2026-12-28.md)
reassesses these ideas; follow the canonical plan and branch policy for new work.

### 1. Optional `.crg` extensions (small)

- Add explicit `--crystal-grammar` flag with updated CLI lifecycle snapshots.
- Implement `@[public]` module composition if a consumer needs it.
- Keep gates green: `make lint`, `make test`, `make spec-crg`, `make spec-logos`
  (when touching grammar lexer/generator), and
  `spec/integration/parameterized_contracts.sh` (when touching
  inline/parameterized rules); run Crystal builds sequentially to avoid shared
  `.crystal-cache` contention.

### 2. Borrowed generator ideas — deferred roadmap

Feature-sized follow-ups inspired by other parser generators. Diagnostic source
spans (`77f84d2`) and token-action layout text (`e204811`) are complete; the
remaining conveniences are deferred behind the correctness plan. The previous P0/P1
implementation labels do not close the reopened C2/C3 interaction defects. Each item needs a focused Red spec
or fixture, implementation, relevant gates, and a plan/ledger refresh before
commit.

#### P0 — Diagnostics completion (completed in `2d60d31`)

Completed:
- Parser/action diagnostic API: `report_error` and `add_diagnostic` accept
  Codespan severity, code, label, note/notes and token/location/exclusive byte
  range targeting; new API names are reserved for parse params.
- Predicate failures attach primary labels from available lookahead while
  preserving fail-fast and recovery callback behavior.
- Syntax errors preserve existing `.message` strings and add expected-token
  notes; `render_diagnostics`/`emit_diagnostics` pass Codespan display config.
- Development docs describe the custom-lexer source/byte-range contract;
  runtime/iCalendar/generated-action specs cover coded diagnostics, spans,
  notes, display styles and snippet rendering.

#### P1 — Menhir-style recovery (implemented in `0b3dd2f`; C2 complete, C3 witness qualification open)

Completed:
- `.y` supports Menhir-compatible space-separated `%on_error_reduce` groups;
  `.crg` supports repeatable comma-separated `on_error_reduce` directives.
  Later declaration groups have higher priority and group members share priority.
- Unknown symbols and terminals are rejected with source locations; `-W` warns
  when a declared symbol never selects an error reduction.
- After conflict resolution, unique highest-priority ready reduce items become
  per-state `on_error_reduce_rule`; table generation uses the rule as the error
  fallback (Menhir §4.1.8) while keeping explicit shifts/reductions, and leaves
  behavior unchanged without directives.
- `--report=errors` (alias `--report=list-errors`) emits `Reachable Error States`
  with replayed token inputs and runtime diagnostic expectations. It declares
  its model, LAC policy, read cost and deterministic ties; incomplete searches
  explicitly retain unknown states and unproved minimality. Shortestness is
  certified only after configuration closure. [Witness contract](error-witnesses.md).
  It is opt-in and excluded from `--report=all` to preserve lifecycle snapshots.
- Runtime/iCalendar/full specs and generated-parser integration cover
  with-directive recovery/status differences and no-directive baselines.

#### P2 — Upstream PSLR parity completion (upstream Lrama; partial in `5667cec`)

Completed in `5667cec`:
- Per-lexer-state path-dependent fallback profiles are built during fallback
  resolution and emitted as `FALLBACK_PROFILE_ACCEPTS`/`FALLBACK_PROFILE_NEXT`;
  generated fallback scanning uses profile transitions (with layout/skip flat-row
  support) while Logos retains its explicit unsupported-profile fallback.
- `--report=pslr` now emits upstream-style `PSLR Summary` (base/total/split
  states, growth, pattern/scanner/inadequacy counts), `PSLR Useless %lex-prec
  Rules` driven by conflict-resolution usage tracking, and when combined with
  `--report=states` emits `PSLR Acceptable Tokens` and `PSLR Scanner Accepts`
  details including profile-0/fallback profile transitions.
- Added `fallback_profiles` and `layout_comments` fixtures, generated-parser
  path-dependent fallback checks, and layout trailing-EOF `layout_text` checks.

Historical P2 follow-up list (not the current queue):
Core fixture/model acceptance below closed in C5/C6; optional capacity controls
remain outside that qualification.
- Port the remaining upstream PSLR conformance fixture families (layout string
  composition, unresolved layout cases, precedence/tie/resolutions and generated
  family matrices) and record any intentional divergence.
- Verify full upstream `LAY-*`/`ACT-*` token-action behavior, including a
  `.crg`/`.y` equivalent for EOF token actions where trailing layout is observed.
- Revisit pairwise inadequacy annotations where scanner-accept rows already
  resolve complete conflicts, and consider configurable PSLR max-state limits in
  the summary instead of `unbounded`.

#### P3 — Bison `%printer` / `%destructor` runtime hooks

Existing `.y` syntax and `Grammar::Printer`/`Destructor` records already model
these declarations, but Crystal generation does not emit runtime behavior yet.

Needed:
- Decide `.crg` spelling (likely token/rule annotations or declarations mapped
  onto the same symbol printer/destructor slots) and validate symbol/tag targets.
- Emit per-symbol printer/destructor dispatch for primitive and declared typed
  semantic channels; invoke destructors on discarded/popped/overwritten values
  and during error-recovery stack cleanup, while printers feed debug traces and
  optional diagnostic labels.
- Avoid destructive cleanup for immutable primitive values and keep behavior
  opt-in so existing parsers are unchanged.
- First task/exit check: a typed object fixture proving printer output and
  destructor call counts match Bison-style discard/error scenarios.

#### P4 — LALRPOP fallible actions, conflict explanations and code layout

Needed:
- Implement the reserved `=>?` action syntax with a documented error contract
  (for example action returns `Result(T, E)`; `Err` reports a labeled diagnostic
  at the action/rule span and triggers normal error recovery/failure status).
- Extend conflict explanations with ordered production/precedence-resolution
  reasons and witness paths, reusing existing counterexample machinery.
- Define a concise generated-code organization pass (grouped sections/modules or
  factored action/table emitters) and lock it with readable-output snapshots.
- First task/exit check: fallible action success/failure/recovery specs in
  generated parsers, plus a conflict report snapshot with an explicit explanation.

#### P5 — ANTLR-style labeled alternatives and opt-in visitors

Needed:
- Pick a label spelling compatible with `.crg` `#` comments (for example
  `@[label(:Name)]` on an alternative); document in `crystal-grammar.md`.
- Lower labeled alternatives to typed variants/helper rules with generated
  per-label result types while preserving action binding/cast behavior.
- Generate opt-in visitor/listener interfaces and traversal helpers; do not make
  generated AST visitors the default (existing non-goal).
- First task/exit check: a labeled expression grammar produces typed alternative
  values and a working visitor in both generated parser backends.

#### P6 — tree-sitter-style conflict declarations and recovery corpus

Needed:
- Add explicit intentional-conflict declarations/validation (`.y` directive and
  `.crg` equivalent) so declared conflicts are separated from accidental ones;
  keep unresolved-conflict validation and reports accurate.
- Add an error-recovery golden corpus organized by malformed-input family
  (expected status, recovered token path, diagnostics/spans and recovery hooks).
- First task/exit check: one conflict declaration fixture and one recovery corpus
  run wired into the existing integration targets.

#### P7 — Grammar-derived fuzzing and sentence generation

Needed:
- Add deterministic grammar utilities for shortest/random valid sentences and
  single-token error injection (seeded, reproducible) under `scripts/` or a
  small library module.
- Use generated inputs to compare parser status/result and error-recovery traces;
  turn failures into minimized fixtures.
- First task/exit check: a deterministic seeded run over MiniLang/iCalendar/PSLR
  fixtures plus a CI-friendly script target.

#### P8 — Logos lexer states and profile support

Needed:
- Generate one Logos lexer per lexer state or an explicit callback/delegation
  layer so `in: STATE` and state transitions work under
  `-Duse_logos_generated_lexer`.
- Implement profile filtering where Logos can support it, or keep explicit
  unsupported-profile errors with documented boundaries; keep default DFA backend
  recommended and unchanged.
- Remove the `Logos remains INITIAL-only` limitation from plan/docs once tests
  pass across states/profiles.
- First task/exit check: stateful lexer fixture and profile fallback behavior
  passing on both default and Logos backends.

#### P9 — Menhir-style compact tables / separate table module

Needed:
- Prototype table encoding/compression or a separate generated table module/flag
  for Menhir `--table`-style consumers.
- Measure generated source size, compile time, binary size and parse throughput;
  adopt only if measurements show a win and keep current default output stable.
- First task/exit check: benchmark entry under `benchmarks/` comparing current
  and compact/separate output before changing defaults.

#### P10 — Optional ASDL red-green AST and cross-syntax schema (experimental)

Status: optional/experimental. Do only when a consumer needs lossless typed ASTs,
visitors, or an IDE-style syntax tree; it is not required for the current `.crg`
or parser-generation phases.

Research basis: [dsisnero/asdl](https://github.com/dsisnero/asdl) is a Ruby
ASDL tool with a lexer/parser/AST model for `module`, sum/product types,
constructors, fields, `*`/`?` quantifiers, `attributes`, and builtin types
(`identifier`, `string`, `bytes`, `int`, `object`, `singleton`), plus a check
visitor and CPython-style C codegen scaffolding. Its Ruby generator side is
still skeletal, so port/reuse the ASDL grammar and validation semantics into
Crystal rather than depending on the Ruby gem.

Needed:
- Port an ASDL lexer/parser/AST/checker into `src/lrama/asdl/` (crystal-native,
  no Ruby runtime dependency), compatible with the `asdl_files/Python.asdl`
  shape and its builtins/comments/attributes. Add parse/validation specs.
- Add an optional `.asdl` schema surface (external file or inline `.crg` block)
  and map grammar alternatives to ASDL constructors/fields (for example an
  annotation on alternatives) while keeping unmapped helper rules transparent.
  ASDL describes abstract syntax only; concrete tokens/punctuation/trivia still
  come from `.crg`/`.y` productions.
- Implement the two-layer red-green runtime:
  - Green: immutable interned nodes/tokens with kind, child IDs, byte widths and
    structural sharing; preserve source exactly including leading trivia/layout,
    comments and missing/error tokens.
  - Red: parent-aware positioned views with typed accessors, spans/line-column
    lookup, sequence/optional fields, visitors/folds, `text`/`full_text`,
    structural equality/hash and error access.
- Integrate opt-in green construction into generated parsers (shift token +
  reduce node/transparent helper; recovery error/missing nodes), expose a typed
  red AST result alongside existing semantic values/actions, and keep all
  current APIs and generated code unchanged when the option is off.
- Explore the cross-syntax benefits explicitly:
  - Use one ASDL schema to type both `.crg` and `.y` frontends, generate default
    AST constructors/actions and visitors, and validate grammar field bindings at
    generation time.
  - Generate better default semantic values/typed reductions from ASDL fields
    (reducing manual action casts) and potentially use ASDL type information for
    diagnostics, conflict explanations and visitor/recovery APIs.
  - Evaluate combining syntaxes: ASDL schema/semantic declarations alongside
    `.crg`/`.y`, with shared IR and cross-frontend conformance fixtures; do not
    replace the grammar syntax or restructure the existing pipeline.
- Incremental foundation: green interning gives structural sharing and reusable
  unchanged subtrees; first support full reparse with green reuse/edit helpers,
  and treat true incremental LR reparsing as a separate later evaluation.
- First task/exit check: parse and validate the reference `Python.asdl` subset;
  generate a MiniLang ASDL schema with typed red nodes, round-trip
  `tree.text == input`, span/visitor/error-tree checks and an identical semantic
  result through both `.crg` and `.y` fixture mappings. Benchmark generated code
  size/memory against current action-built ASTs and keep AST mode opt-in.

## Principles

1. Correct recognition, tokenization, semantic actions and recovery take priority
   over conveniences, generated-code appearance and performance.
2. Preserve supported `.y` behavior; isolate opt-in experimental lexical semantics
   and document backend differences with evidence.
3. Reproduce bugs before repairs; test feature combinations and execute generated
   parsers. Never weaken assertions or hide errors behind normalized snapshots.
4. Reports must describe real parser behavior; replay error witnesses against the
   resolved tables and preserve complete observable results.
5. Finish each phase with sequential gates, evidence, an actionable next task and
   commit/sync. Keep `main` as the vendor/parity baseline.
