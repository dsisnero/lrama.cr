# U0 progress: instance identity, tags and generated names

This follows binding checkpoint `86ae813` on `chore/vendor-main-update`.
Normative source is the frozen `15a5a018d11f59d04503b7591ce716d35f2bb565`;
ordinary vendor stays at `6e5d75d`. U0 remains open.

## Source and behavior

Frozen `Parameterized::Resolver#created_lhs`/`create_lhs` and
`Grammar#normalize_rules` define the contract. Full call expressions identify
instances; flattened generated names do not. Repeated explicit tags must agree
with the first instance's effective tag. A first explicit tag must agree with a
`%type` declaration for the generated name. Errors identify the conflicting use
and the prior instantiation or declaration. Untagged recursion may reuse a tagged
instance. New names skip declared terminals, ordinary nonterminals and existing
instances, using `_2`, `_3`, etc. as necessary.

The old native `Rule#lhs_tag` metadata retains its template/use tag even when
a declared `%type` controls the resolved symbol and modern cache tag. This is a
retained pinned-API projection, not full latest-source rule-metadata parity.
The old native `created_lhs(String)` and mutable `created_lhs_list` projections
remain available. Lowering uses the expression-keyed overload; allocation also
appends its IDs to the existing array. This component does not certify every
mutation of legacy/public cache projections or change ledger decisions.

## Red and Green

The preceding binding checkpoint supplies the fresh normal/inventory baseline.
`crystal spec spec/vendor_instance_identity_spec.cr` initially has
[eight examples, six failures and one error](red.txt). Conflicting tags are
accepted, distinct calls share a flattened name, and a declared terminal collides
with the generated nonterminal. The equal-tag recursion control passes.
Two test-authoring compilation mistakes (the native exception's namespace and
nullable `Exception#message`) were corrected before recording this behavior Red.

The same eight source strings run through the real frozen Ruby pipeline:
[source inputs](source-cases.json) and [observations](source-controls.jsonl).
Five conflicts, same-tag recursion, reserved-name allocation and distinct
flattened-name calls agree with the maintained native expectations. To reproduce
from the candidate checkout, with `oracle` set to the frozen source directory:

```sh
ruby -rjson -e '
  $LOAD_PATH.unshift(ARGV.shift + "/lib")
  require "lrama"; require "lrama/pipeline"
  JSON.parse(File.read(ARGV.shift)).each_with_index do |source, index|
    begin
      grammar = Lrama::Pipeline.new.build_grammar(source, "instance.y")
      puts JSON.generate(index: index, productions: grammar.rules.map { |r| [r.lhs.name, r.rhs.map(&:name)] })
    rescue => e
      puts JSON.generate(index: index, error_class: e.class.name, error: e.message)
    end
  end
' "$oracle" docs/receipts/vendor-instance-identity/source-cases.json
```

[Green](green.txt) keeps those assertions and adds a ninth control for the
pinned public tag projection. The first type-registry run exposed that
projection regression; [its focused Red](projection-red.txt) reproduces it.
Restoring the existing metadata priority leaves the effective cache conflict
checks intact and preserves the unchanged type-registry oracle. Two additional real-parser fixtures
exercise reserved names and distinct call expressions, including repeated reuse.
The shared source/native matrix checks exact production shapes and runtime output
on both frontends and both generated lexer backends.

## Acceptance and remaining work

The default and actual Logos suites each pass 1,707 examples; lint checks 230
files. The generated matrix passes 37 source C controls, 74 C action projections
and 148 native parser configurations. [Gate exits](gates.json) record these and
parameterized/registry, rule-builder, normalized-rule and type/tag compatibility,
isolated inventory and build. Console copies remove colors/trailing whitespace;
original logs remain in owned `temp/vendor-update-logs/` files.

The required `make spec-vendor-intake` remains Red for the exact latest-library
production graph: four examples, three passing normal controls and one graph
failure, with no setup errors. The repaired original tagged control stays normal.

Next add pure-forwarding alias/midrule and explicit different-member conversion
Reds against `Inline::Action#forwarded_position` and
`RuleBuilder#add_parameterized_action`. Preserve saved side-effect actions and
locations, finish empty/default/type/diagnostic integration, then install and
qualify the frozen stdlib. See the [active packet](../../handoff/vendor/INLINE.md).
Full source/identity review, real Porting migration, main qualification and
main → core → ergonomics integration remain required. Pins, ledger counts,
exported decisions, native boundaries, root shared store and stash are unchanged.

## Subsequent U0 work

[Pure forwarding](../vendor-inline-forwarding/README.md) completes the next
component recorded above. Ordinary defaults, native cross-member conversion,
nominal types/diagnostics and latest-library integration still gate U0.
