# Symbol::Id and nullable Type tags — complete

Baseline: ruby/lrama `v0.8.0-193-g6e5d75d9`,
`6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Implemented contracts

- Symbol stores a `Grammar::Symbol::Id` with name/kind readers, required keyword
  construction, token conversion for Ident/Char/Str, exact-class/kind/name equality,
  and `char?`/`ident?`. Invalid token conversion raises the upstream message.
  Identity has no token text API or source location.
- Type requires `id:` and `tag:` keywords, retains the exact Id/tag objects,
  accepts nil tags and compares class/id/tag values. Subclasses and unrelated
  objects follow the characterized Ruby equality contract.
- Grammar#add_type records nil tags. Parser `%type` and `%nterm` paths retain
  untagged declarations. A later untagged `%type expr` clears an earlier tag during
  resolution, matching the pinned Ruby oracle.
- The existing resolver converts tokens at its boundaries; lookup, aliases and
  tag resolution use identity values. Nonterminal definition locations live in
  the resolver's map, retaining the first available location as upstream does.
  Nonterminal precedence diagnostics retain their original line numbers.
- Rule display, state reporters, name-conflict warnings, and code generation use
  Symbol#name. Character classification uses Id#char? and Id#ident?. Printer,
  destructor and error-token identifier selection uses kind/name rather than
  comparing a source token with an Id.
- Old rule builders and declaration records still carry source tokens until the
  grammar-node migration. Synthetic accept/EOF rule tokens use internal locations;
  original rule tokens and user diagnostic locations are retained.

## Tests and evidence

The first Id specs failed because the class did not exist. The nullable parser
regression failed because the parser discarded the second untagged declaration.
After implementation, 148 native examples pass. The new Id specs cover all three
conversion kinds, invalid input, exact runtime class and unrelated-value equality.
Type specs preserve earlier equality assertions using current Id values, add nil
and source-object-sharing checks, and exercise parser-to-resolver tag clearing.
Resolver specs cover aliases, kind distinctions and first definition locations.
Existing precedence validation specs keep exact line-number assertions.

```bash
make spec-identity     # compare complete outputs against checked-in Ruby source
make spec-precedence  # existing required-constructor and runtime oracle checks
make lint
make test
make inventory
make build
make spec-logos
make spec-alys
(cd lrama && GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 \
  PATH="$HOME/.local/share/mise/installs/ruby/latest/bin:$PATH" \
  bundle exec rspec spec/lrama/grammar/symbol_spec.rb spec/lrama/grammar_spec.rb)
```

The focused upstream run passes 28 examples. `spec-identity` runs the paired
`scripts/audit/symbol_identity.{rb,cr}` probes and compares all output lines; saved
[Ruby](symbol-id-type/ruby.txt) and [Crystal](symbol-id-type/crystal.txt) outputs
agree on 16 observations. Set `RUBY=/path/to/ruby` to choose an interpreter.
Scratch output stays in `temp/symbol-id/`. Normal native tests need no Ruby.

No upstream tests, reference pins, dependency pins or regex manifests changed.
The old Type fixture form is recoverable from host `0ed4e77`; its lexer token Ids
and positional constructors were replaced with current Ids/required keywords,
without removing its equality or location-independence assertions.

## Explicit scope and remaining differences

- Symbol and resolver aggregate rows remain partial/unaudited. This feature does
  not sign off enum naming, character-code allocation, token redeclarations,
  destructor precedence, undefined-symbol diagnostics, or complete parser parity.
- Native Symbol construction and grammar/resolver entrypoints retain token and
  positional convenience adapters for the existing frontend. Stored identity is
  always Id; the Type constructor uses the current required keyword form.
- The existing frontend's ASCII character validation remains in the resolver,
  now reading Id name/kind instead of mutating token errors. Current upstream's
  broader character escape/code handling remains a separate frontend audit.
- Rank/line/rule-ID domains remain native Int32; nil-symbol exception and
  precedence sorting/freezing gaps remain visible in the Precedence feature.
- New grammar nodes/actions and stricter current resolver behavior are queued;
  there is one resolver and one symbol identity system, not parallel replacements.

## Next active feature

[Counter bounds and integer domains](counter-bounds.md). Characterize Ruby's
Int32 and wider boundaries first, audit rule-ID consumers, and use checked
adapters if standalone arbitrary-precision counters feed bounded grammar IDs.
The declaration probe still exposes Counter overflow and the action API rename.
