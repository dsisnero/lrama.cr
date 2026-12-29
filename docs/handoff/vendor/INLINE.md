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

The accepted statement-action component uses structured operands/prefixes for
once-only effects, saved values and following midrules, with separate native and
C renderers. [Evidence](../../receipts/vendor-inline-actions/README.md). The old
expression-only contract remains on its existing compatibility path until the
reviewed migration. Do not paste the source's generated `YYSTYPE`, `YYLTYPE`,
`yyval`, C arrays or `YYLLOC_DEFAULT` strings into native output. Logical locations,
empty defaults, forwarding inference and the new library remain incomplete.

## Concrete next implementation

1. Keep the tagged standard-library Red required. Add a real source-C/native
   consumer with a multi-symbol inline location assigned/read through a following
   midrule. Assert its logical range and once-only side effect. The current
   structured location path explicitly rejects this missing transport.
2. Extend `Inline::Program` with logical location operands, ordered location
   prefixes and dependency-only replay. Keep original source spans and separate C
   and Crystal renderers. Never replay user side effects to reconstruct locations.
3. Complete shared-alternative midrule/default-value transport, whole-value and
   location reference shifts. Existing repeated/sibling/nested/empty/saved-value
   consumers and parser reuse must stay Green.
4. Port arity-aware inline binding, pass-through tag inference and cycle ancestry;
   then update the native standard library from the frozen source. Keep concrete
   location/default-value and action timing behavior observable in real parsers.
5. Cover empty defaults, explicit tag conversion, native AST/object types used
   only by inline locals, locations used only by later alternatives and cycles,
   plus the existing aliases/nesting/midrules/reuse cases. Qualify original source
   spans and C diagnostic directives alongside value/location behavior.
   Run both frontends and actual generated programs. Promote the repaired tagged
   contract into normal gates; only then claim this dependency complete.

No source pin, ledger migration or main/core/ergonomics forward merge is qualified
by the syntax control alone. U0's remaining IELR/table/source review also remains
required. The temporary unsuffixed ordinary-RHS location compatibility path must
be removed only with the latest-source oracle/extent migration, preserving strong
paired assertions rather than editing them to fit native output.
