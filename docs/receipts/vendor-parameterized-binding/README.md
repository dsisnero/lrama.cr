# U0 progress: arity, binding and forwarded tags

This follows `bc1e6a5` on `chore/vendor-main-update`. Normative intake source is
`15a5a018d11f59d04503b7591ce716d35f2bb565`; the committed vendor pin stays
`6e5d75d`. U0 and the latest-library dependency remain open.

## Behavior and boundaries

Inline lookup selects the last definition of the same name **and arity**. A bare
terminal does not invoke a parameterized overload; later ordinary definitions
shadow inline ones at the same arity. Resolver-owned binding accepts a parameter
as a rule name, validates its arity, preserves symbol parameters which do not
hide a callable rule, and keeps caller arguments separate from naming bindings.

`Rhs#forwarded_value` recognizes only a plain, untagged value assignment. Common
tags come from actual forwarded values; differing alternatives or side effects
do not invent a tag. Declaration/terminal aliases participate in lookup. A whole
untagged union value can pass through without an invented member read. Named
parameters are numbered before equal arguments erase their distinction.

Inline calls in ordinary templates expand before lowering. Cloned nodes carry
call ancestry, with rejection of cycles revealed after substitution. Instance
size/expression metadata follow the frozen source; expansion/type traversal
rejects the source's 200-symbol bound rather than reporting an absent type.

The two-argument native `Binding` adapter retains its existing projections and
the public cache-array contracts remain intact. Resolver-owned three-argument
binding enables the new behavior. Other explicit-action projections at the old
pin remain compatible. This is not certification of every new resolver API:
modern instance-name allocation/tag conflicts, complete forwarding optimization,
ordinary/implicit defaults, conversions, inline-only nominal types, exact C
diagnostics and the latest stdlib still require integration.

Source evidence: frozen `parameterized/resolver.rb`, `parameterized/rhs.rb`,
`binding.rb`, `inline/resolver.rb` and the neighboring parameterized cases in
`spec/lrama/grammar_spec.rb`.

## Red and Green

Fresh preflight/lint 228/default 1,682/real inventory 1,982 pass before changes.

- [Arity Red](arity-red.txt): three examples, one assertion failure and one
  runtime error; the inline-last control passes. Native selects a two-argument
  definition for a bare terminal and ignores an ordinary shadowing definition.
- [Binding/tag Red](binding-red.txt): six examples, one assertion failure and two
  errors expose the missing forwarded tag, duplicate named arguments and a
  rule-valued argument which fails to bind.
- [Original tagged Green](tagged-green.txt): the unchanged original assertions
  pass. That example is promoted into normal `vendor_suffix_composition_spec`.
  Its fixture-relative path was adapted after the move; the temporary missing
  file error is not counted as a behavior Red.
- [Required current-source Red](library-graph-red.txt): the acceptance target is
  now four examples with one production-graph failure and zero setup errors.
  Three normal controls, including the repaired tagged equivalence, pass.
  `suffix_latest_productions.json` is regenerated and checked by
  `scripts/audit/vendor_suffix_graph.rb` against the actual frozen Ruby pipeline; its exact nine productions still differ from the old native library.

No original assertion is removed or weakened. Comparing two native spellings is
kept distinct from comparing native behavior with current source.

## Integration

Fifteen maintained binding specs cover overloads/shadowing, common/unknown tags,
equal arguments, callable arguments/diagnostics, dynamic cycles, whole values,
argument naming and rule-name shadowing. Eight source/native runtime fixtures
exercise the positive contracts. The full `make spec-vendor-inline` matrix now
has 35 source C controls, 70 C action projections and 140 native parser
configurations, with exact expected outputs, production-shape checks, both
frontends and both generated lexer backends.

Final [gates](gates.json) record lint 229, default/Logos 1,698, the matrix,
parameterized/registry controls, isolated inventory 1,982 and build. Additional
[boundary checks](boundary-gates.json) retain action, rule-builder, normalized
rule and type/tag compatibility. `make spec-vendor-intake` stays a strict
nonzero acceptance gate for the latest library graph. Console archives strip
terminal colors/trailing whitespace; original logs stay in owned `temp/` files.

## Next

Add source-derived instance-cache Reds for conflicting tags on repeated calls
and names colliding with declared terminals/nonterminals. Port the source's
expression-keyed instance registry/name allocation, then finish alias forwarding,
default/conversion/type and diagnostic integration and install the frozen stdlib.
Keep the exact nine-production graph required until it passes together with real
stdlib consumers. U0's remaining source/identity review, real Porting migration,
main qualification and branch forward merges remain required.

No vendor/Racc/PSLR pin, ledger decision, exported status or native-extension
boundary changes in this checkpoint. The root shared store/stash stay preserved.

## Subsequent U0 work

[Instance identity and allocation](../vendor-instance-identity/README.md) now
complete the next component recorded above. Latest-source library/default and
forwarding/conversion integration remains required; U0 is not closed.
