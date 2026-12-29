# Required U0 dependency: typed inline/standard-library semantics

The suffix parser accepts the latest composition syntax, but
`make spec-vendor-intake` must remain a required, non-allow-failure U0 exit check.
The unchanged tagged upstream fixture fails because the current library leaves
`preceded` as an untyped nonterminal and cannot translate its `$$` assignment.
Do not remove `%union`, tag checks, code comparisons or the tagged fixture to
claim integration. The separate untyped syntax control is already maintained.

## Source and implementation boundary

Normative source is `15a5a018`:

- `lib/lrama/grammar/inline/action.rb`: ordered expansion prefixes, saved results,
  forwarded values, location dependencies and rewritten following midrules.
- `inline/action/expanded_action.rb`, `stack_action.rb`, `generated_code.rb`:
  generated C fragments and whole stack-value references.
- `parameterized/resolver.rb` and `rhs.rb`: arity, explicit/inferred tags and
  pass-through values; `lib/lrama/grammar/stdlib.y` changes defaults and overloads.

Native `Inline::Resolver#replace_action` still substitutes the inner text into
outer references. It cannot guarantee once-only effects. The source's replacement
is not directly renderable by the Crystal backend: it emits `YYSTYPE`, `YYLTYPE`,
`yyval`, C arrays and `YYLLOC_DEFAULT`. Native generation currently rewrites user
`$`/`@` references, without a renderer for those generated C constructs.

## Concrete next implementation

1. Keep the recorded tagged Red. Add an actual source-C/native-Crystal consumer:
   a tagged inline `ticked(X)` increments a counter and returns a value referenced
   twice by its caller. Expected counter is one, with identical returned values.
2. Introduce a structured inline expansion plan carrying ordered action prefixes,
   result kind (forwarded slot, saved local/stack slot, empty), explicit tag and
   logical location calculation. Preserve original source nodes/spans. Render C
   for source-shaped code projections and Crystal through the existing semantic
   channel; do not reinterpret generated C with string substitutions.
3. Port the source ordering, reference shifts (including whole stack values),
   saved results, following midrules and location dependencies onto that plan.
   Preserve every current parser/runtime assertion and boundary.
4. Port arity-aware inline binding, pass-through tag inference and cycle ancestry;
   then update the native standard library from the frozen source. Keep concrete
   location/default-value and action timing behavior observable in real parsers.
5. Cover empty/nonempty alternatives, adjacent/nested inline calls, aliases,
   explicit tag conversion, later midrules, locations used only by later
   alternatives, malformed cycles and parser reuse. Run default/Logos and actual
   generated-runtime checks. Promote the repaired tagged contract into normal
   gates; only then claim this dependency complete.

No source pin, ledger migration or main/core/ergonomics forward merge is qualified
by the syntax control alone. U0's remaining IELR/table/source review also remains
required. The temporary unsuffixed ordinary-RHS location compatibility path must
be removed only with the latest-source oracle/extent migration, preserving strong
paired assertions rather than editing them to fit native output.
