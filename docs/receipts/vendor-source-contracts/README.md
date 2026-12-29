# Latest-vendor source contracts — active

Normative source: `15a5a018d11f59d04503b7591ce716d35f2bb565`; ordinary vendor
checkout remains at `6e5d75d`. The isolated oracle is checked out separately.
The exact suffix fixture comes from the final commit's
`spec/lrama/grammar_spec.rb` and is maintained in
`spec/fixtures/vendor/suffix_composition.y`.

The actual latest Ruby pipeline accepts suffix composition and proves normalized
rule/action equivalence with explicit standard-library calls: nine rules.
[Oracle](suffix-oracle.json), [collector](suffix-oracle.rb).

Before native behavior changes, the maintained two-example contract confirms:

1. The untyped explicit-call control prepares/translates successfully, but call
   suffix syntax is rejected at `terminated(X, ';')*` in a parameterized definition.
2. The original tagged upstream fixture also exposes the old standard-library
   pass-through/type semantics: translation cannot infer `$$` for `preceded`.

[Actual Red](suffix-red.txt): two examples, two runtime contract errors, no pending.
These are grammar/semantic behavior failures after successful compilation; neither
is an environment setup failure. Earlier fixture-adapter compile errors were
corrected before recording this contract. Keep both assertions intact.

The syntax checkpoint below resolves the first Red. Changed typed pass-through,
inline and standard-library semantics remain open; the subsequent
[saved-action component](../vendor-inline-actions/README.md) preserves once-only
results and midrule transport. Full U0 acceptance, source/identity review, real
migration and forward branch qualification remain outstanding.

## Syntax component Green; U0 integration remains open

The parser now composes call suffixes in all three contexts, retaining outer
aliases/tags and nested call structure. Two normal maintained examples pass.
Normal integration passes lint 225, default/Logos 1,646 each, generated lexer
contracts, 24 parameterized observations with eight native/two source C parses,
21 registry observations with twelve native/three source C parses, inventory
1,982 and build: [gates](suffix-gates.json).

Existing unsuffixed ordinary-RHS extents are retained while the committed vendor
pin stays old. The latest-source extent migration remains explicit U0 work; no
old paired oracle was edited to fit output.

The unchanged tagged fixture is a required explicit acceptance target,
`make spec-vendor-intake`, outside the default discovery glob until its semantic
dependency is repaired. It returns nonzero on failure; there is no pending,
skip or allow-failure conversion. Its assertions are unchanged. Normal syntax
Green is not full U0 Green. [Concrete inline bridge](../../handoff/vendor/INLINE.md).

The exact required target currently runs three examples: both normal syntax/AST
controls pass and the tagged case reports the intended missing-`$$`-tag runtime
error. [Required acceptance Red](typed-required-red.txt). Its moved-fixture
adapter was corrected before recording this Red; no setup error is counted as a
contract failure. U0 is explicitly incomplete.

Archived console logs normalize trailing whitespace only; original command
outputs remain in the owned temporary evidence directory.
