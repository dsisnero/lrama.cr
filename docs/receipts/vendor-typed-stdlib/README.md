# U0 typed inline and standard-library integration

This follows `950d98c` on `chore/vendor-main-update`. Normative intake source is
frozen `15a5a018d11f59d04503b7591ce716d35f2bb565`. The ordinary vendor submodule
and ledger baseline stay at `6e5d75d`; no migration or forward merge is qualified
by this component alone.

## Implemented contracts

- Empty ordinary parameterized alternatives without actions initialize their
  value through a structured zero operand. Effective declared/inferred tags
  select the native literal; an untyped `%union` does not invent a member.
  Explicit empty actions and ordinary user productions retain their contracts.
- Plain forwards between `Int32`, `Int64`, `Float32` and `Float64` convert the
  actual native value. Conversion metadata survives nested expansion, shifting
  and saved results. C projection retains C member assignment and its conversion.
  Known primitive conversions outside that numeric set report an unqualified
  operation instead of silently relabeling values.
- Inline-only nominal class/struct tags enter the generated semantic channel
  even when their defining inline symbol disappears. Standalone generated
  parsers qualify these cases without rewriting generated namespaces.
- C inline bodies enter the helper's source line and return to the enclosing
  action's line. Saved bodies retain call-site provenance. Real compiler checks
  locate deliberate missing helper/caller functions at their source lines.
- Tagged zero-arity inline definitions parse through both frontends. Implicit
  inline values retain aliases, later numeric positions and empty first values;
  reading a typed explicit empty action which assigns no value is rejected.
- Native `stdlib.y` is byte-identical to the frozen source's library, SHA-256
  `cbd3928eb7826fd3ce04f1d6b4457aef44631ec588c2c36635913838fc9a812c`.
  Options, inline sequences and list builder overloads execute through real
  generated parsers. The original exact nine-production graph is now Green and
  promoted verbatim into normal `vendor_stdlib_spec`, with the explicit
  `make spec-vendor-intake` target retained.

The expression-only compatibility adapter, two-argument native Binding adapter,
legacy cache-array/public rule metadata projections and existing assertions
remain intact. Statement/expression ambiguities outside the structured assignment
and location contracts are not newly certified by this component. Plain ordinary C assignment projections can be retained even
where source elides the default assignment; the shared harness checks their
production shape and actual C behavior against the source.

## Red and Green evidence

Fresh root/candidate baseline receipts precede changes. Root's known shared-store
mismatch is retained; isolated preflight/lint/default/inventory pass.

| Contract | Recorded Red |
| --- | --- |
| Typed empty and inline conversion | [Two unit failures](red-default-unit.txt); real parsers fail [Nil → Int32](red-empty-runtime.txt) and [Int32 → Float64](red-inline-conversion-runtime.txt), while source C controls pass |
| Ordinary conversion | [Unit](red-ordinary-unit.txt) and [actual parser](red-ordinary-runtime.txt) reproduce Int32 → Float64 relabeling |
| Nonnumeric source in numeric forwarding | [Ten examples, two failures](red-nonnumeric-boundary.txt) initially allow ordinary and inline String → Int32 generation |
| Unsupported ordinary primitive conversion | [Eight examples, one failure](red-primitive-boundary.txt), because generation initially accepts the unsupported operation |
| Inline-only nominal channel | [Unit](red-nominal-unit.txt) and [generated compile](red-nominal-runtime.txt) fail because the value union excludes the returned object |
| C source directives | [Two unit failures](red-lines-unit.txt); [compiler comparison](red-lines-compiler.txt) reports helper line 14 instead of source line 12 |
| Zero-arity inline tag | [Unit](red-zero-arity-unit.txt) and [consumer](red-zero-arity-runtime.txt) reject valid source syntax |
| Implicit inline defaults | [Four examples, three failures and one error](red-inline-defaults-unit.txt); [consumer](red-inline-alias-runtime.txt) loses an alias on an empty option alternative |
| Forwarded/implicit stack indices | [Actual C parser comparison](red-stack-index.txt) exposes closing-slot versus forwarded-value-slot selection; implicit indices remain at the expansion end |
| Latest library | [Four examples, one production-graph failure](red-library.txt), with the three normal controls passing |

The preceding source checks use the real frozen Ruby pipeline. A test initially
assumed implicit-rule indices followed value slots too; the source compiler
control disproved that assumption. The corrected assertion retains its exact
expansion-end offset and is a control, not a behavior Red. Two nominal-test
setup mistakes (a name colliding with Crystal's built-in generic Box and a spec
expectation's arity) were corrected before recording behavior Red. Test harness
stdlib loading and recovery flags were also aligned with each provider's actual
entrypoint; missing setup is not counted as a contract failure. The generated
parser stderr is now retained when an execution fails.

Lint checks 237 files; default and actual Logos each pass 1,734 specs. The full
matrix passes 82 source C controls, 164 native C action projections, 328 native
parser configurations and six compiler-location checks. [Final gates](gates.json)
and console receipts record integration. [Acceptance reruns](acceptance-gates.json)
cover the final numeric-source and stack-index refinements; the preceding
[integration record](integration-gates.json) supplies unchanged registry/lowering
and type compatibility checks. No original assertion
is removed or weakened. The exact graph's fixture paths were adjusted only when
moving the unchanged assertions into normal discovery.

## Integration scope and limits

The combined matrix includes the preceding 39 controls, 17 default/conversion
cases, two inline-only nominal values, 22 standard-library consumers and two
stack-index contracts. Both
native frontends, both generated lexer backends, frozen source C and native C
projections are required. The library cases cover empty/present/custom options,
inline sequences, unvalued and builder lists, separation, nesting/aliases,
explicit empty rejection, enabled recovery and parser reuse. Six deliberate C
compile failures separately check helper/caller diagnostic locations.

The source/native audit tools now load the stdlib through the real Pipeline /
Stdlib entrypoints. Source-elided actions use a real rule origin when projecting
an existing native assignment. Exact production-shape and output checks remain.
Nominal cases compile as standalone outputs because wrapping a generated typed
parser in an extra test module would invalidate its absolute semantic namespace.

Numeric evidence covers finite representable values, including positive and
negative fractional truncation. Native checked widths and conversion exceptions
remain native boundaries; this is not certification of every C scalar domain.
Nominal zero construction, nullable/pointer conversions, qualified/generic type
syntax and arbitrary nominal conversions remain unqualified. Unsupported
primitive forwards and zero types are reported explicitly. No new whole-API
parity or completion status is claimed by these runtime checks.

## Next U0 work

Review all ten historical ported retirement candidates, starting with the removed
lexer trivia helpers and `Reporter::Ielr#lalr_isocores_with_splits` versus current
`isocore_groups`. Add latest-source omitted-state/creation-order and IELR redirect /
unreachable-state Reds before changing supported analysis behavior. Review the
remaining 418 changed / 257 retired / 2,327 added occurrences and 334 stale claims;
regenerate the real full proposal, then perform revision-checked Porting migration
and source-pin change in the isolated store. Main acceptance and main → core →
ergonomics gates remain required before E2. See [U0](../../handoff/vendor/U0.md).

The root shared store and original stash stay preserved. Ordinary parity counts,
exported decisions, vendor/Racc/PSLR pins and established native boundaries remain
unchanged at this checkpoint. Console archives normalize colors/trailing
whitespace only; owned `temp/vendor-update-logs/` files retain original outputs.

## Ergonomics handoff refresh

Implementation is published on `chore/vendor-main-update` at `18e0c45`.
Product spec/tool paths above refer to that isolated candidate. This branch
mirrors handoff/receipts only; its product code is not forward merged.
Root preflight, lint 283 and default 1,930 pass. [Root gate receipts](root-gates.json)
retain the known shared-store/export inventory mismatch; isolated inventory
passes 1,982 rows. Main/core/vendor pins, root ledger export and original stash
remain preserved. U0 continues with retirement/analysis/table review and real
migration/main qualification before forward merges; E2 remains paused.

A filesystem AppleDouble sidecar masquerading as a Git pack index was verified
by its `00051607` header and reversibly quarantined under owned `temp/`.
The real pack/index passed `git verify-pack`; main/core refs and the original
stash ID remained unchanged. Git status no longer reports that metadata error.
