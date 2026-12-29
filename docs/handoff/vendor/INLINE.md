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

The accepted saved-action component now has [logical ranges and shared saved
reductions](../../receipts/vendor-inline-locations/README.md): pure range replay,
custom locations, empty/default ranges and primitive inline zeros, with separate
C/native rendering and retained source provenance. The old expression-only path
remains until reviewed migration. Broader defaults, inferred tags, overloaded/
higher-order binding, native nominal types and the new library remain incomplete.

## Concrete next implementation

1. Keep the tagged stdlib Red required. Add an arity/last-definition Red:
   `%token helper A B`, inline `helper(X): X` and `helper(X,Y): Y X` must lower
   `helper helper(A) helper(A,B)` to `helper A B A`. The frozen source passes;
   native lookup still chooses inline definitions by name alone. Also cover a
   later ordinary definition shadowing inline at the same arity.
2. Port arity-aware binding, `Rhs#forwarded_value`, explicit/common tag inference
   and cycle ancestry, including a parameter used as a rule. Preserve the saved
   value/location consumers and every existing assertion/old-pin oracle.
3. Finish implicit/ordinary defaults, explicit conversions, native AST/object
   types used only by inline locals, and source C diagnostic directives. Keep
   source spans and unknown/incomplete native boundaries explicit.
4. Update the native stdlib from the frozen source, with real empty/nonempty,
   overload, alias, nested, recovery and parser-reuse consumers on both frontends.
   Promote the repaired original tagged contract into normal gates. Only then
   claim the typed-inline/stdlib dependency complete.

No source pin, ledger migration or main/core/ergonomics forward merge is qualified
by the syntax control alone. U0's remaining IELR/table/source review also remains
required. The temporary unsuffixed ordinary-RHS location compatibility path must
be removed only with the latest-source oracle/extent migration, preserving strong
paired assertions rather than editing them to fit native output.
