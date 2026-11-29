# Symbol::Id and nullable Type tags — queued, next active area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
The Precedence contract is complete; begin here after the normal resume gates.

## Contract and existing implementation

Upstream `lrama/lib/lrama/grammar/symbol.rb` defines `Grammar::Symbol::Id`:
name and kind readers, required keyword constructor, `from_token`, equality by
exact class/kind/name, and `char?`/`ident?`. Symbol takes this identity rather than
a lexer token. Type (`lrama/lib/lrama/grammar/type.rb`) takes an Id and nullable tag.
Native Symbol currently stores `Lexer::Token::Base`; `name` delegates to s_value.
Native Type still stores a token and non-null tag; Grammar#add_type drops nil tags.
Do not introduce a second symbol resolver beside the existing one.

## Ordered work

1. Read upstream Symbol/Type specs and `grammar/symbols/resolver.rb`; inspect native
   `grammar/symbol.cr`, `grammar/type.cr`, resolver, parser and add_type callers.
   Audit every use of Symbol#id for token subclasses, location, alias and raw text.
2. Characterize Id construction, all token kinds and invalid conversion, equality
   including other classes, and nullable Type equality/shared-object mutation.
   Preserve source locations on the relevant token/node paths when splitting Id.
3. Introduce Id and adapt existing resolver/parser consumers in one coherent
   feature; avoid a duplicate identity system or losing diagnostic locations.
   Full grammar-node/action replacement remains the following larger area.
4. Cover end-to-end grammar declarations and typed/non-typed resolution. Re-run
   Precedence, Reference and report regression tests, Logos and Alys integrations.
5. Update the four partial Type rows and new Id rows from actual evidence;
   do not promote whole Symbol/parser classes from identity-only checks.
6. Refresh the handoff, complete the gates and commit before Counter bounds.

## Completion gates

`make lint`, `make test`, `make inventory`, `make build`, `make spec-precedence`,
`make spec-logos`, `make spec-alys`, and focused current upstream specs. Keep
regex manifests and current vendor pin unchanged. Counter and action migration
remain independently visible differences in the paired declaration probes.
