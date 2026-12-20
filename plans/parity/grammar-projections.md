# Grammar-root code and hook projections — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.

## Capability and acceptance

Preserve source declaration tokens and their metadata in evaluated grammar-root
hook fields. Represent initial-action and union code using the existing typed
Code wrappers, and expose percent-code values as source-compatible strings.
Keep canonical declaration nodes and native generated execution syntax. This
replaces the existing flattened projections, not the declaration/evaluation model.

Integrate generator consumers at the native output boundary. Compare complete
root/code/hook observations with Ruby, including node/token identity, spans,
replacement/order, wrapper metadata/delegation, value equality and code translation.
Exercise library setters and native compatibility views, then preserve the shared
semantic/runtime execution matrix across both grammar and generated lexer modes.

Shared exit: source-derived native tests and full paired observations pass;
all changed consumers generate/execute correctly; scoped canonical decisions,
verification/completion records and migration notes are accurate; lint, tests,
inventory, build, Logos and Alys pass. Keep Ruby object/number/freezing domains,
source C output and native source-language differences explicit. Do not re-audit
the deferred resolver or change bitmap storage. Commit and sync the whole phase.

## Implemented source-shaped fields

All five root hooks now retain their actual declaration identifier tokens rather
than copied names. Initial actions use the existing `Code::InitialActionCode`
wrapper; unions retain `Code::NoReferenceCode` and the explicit declaration line.
Both wrappers share the exact canonical node's UserCode token, including its
location and reference cache. Percent-code entries expose source `name`/String
`code` readers, preserve duplicates/order, and retain native `id` as a name alias.

`set_union` and `add_percent_code` have source-compatible setter/append behavior
and return the actual stored union/array. The native raw `union_code` view derives
from the canonical union, so replacement/clearing cannot leave a stale second
code value. Raw-token initial-action assignment and positional Union/PercentCode
constructors remain native adapters. Token::Base now supplies its missing column
alias, enabling the existing Code column delegate. Code equality compares class,
type and token value; native hashing is consistent with that value equality.

The generator extracts hook `s_value` and initial-action `token_code` at its
Crystal output boundary. Source C utility translation remains available through
code wrappers; it is not used to emit native initial actions. Generated syntax,
callback arguments and runtime behavior remain unchanged.

## Library migration and boundaries

These root getter types intentionally replace old native flattened projections:

- Read a callback name with `grammar.after_shift.try(&.s_value)` (and the four
  analogous hooks). Assign located identifier tokens instead of strings.
- `grammar.initial_action` is a wrapper. Read `s_value` for text or `token_code`
  for the original native token and its flags/metadata; its type and forwarded
  line/column/references are available directly.
- `grammar.union.code` is a NoReferenceCode wrapper. `union_code` remains the
  native raw-token view and its setter updates/clears the canonical union.
- Percent-code `code` is a String and `name` is the source reader; `id` remains
  a native alias. Read percent-code source spans from canonical CodeDecl nodes.

At this checkpoint, root printer/destructor/error-token collections used native
CodeDeclaration projections (resolved by [declaration-code contracts](declaration-code-projections.md)); their existing symbol/runtime consumers were not
re-audited. Ruby dynamic inputs, integer/freezing domains, ERB/C output, native
String/record identity conventions and broader reference-language contexts remain
explicit boundaries. Source Code#== value behavior is completed; native value
hashing and PercentCode struct equality are deliberate target conventions.
The class/constructor/evaluator/translation claims remain partial at these bounds.
Native PercentCode constructor compatibility refers to positional UserCode inputs;
new library code should use the source `name`/String `code` shape.

## Source-derived acceptance

`make spec-grammar-projections` compares **20 complete observations per frontend**
without filtering: five root states before/after prepare; direct setter/clear
behavior; three wrapper-class equality matrices; and ten full reference/translation
cases. It covers all hook identities/spans, duplicate declarations and names,
source-token/reference-cache sharing, wrapper metadata/delegation, protected C
literals/comments, Unicode offsets, successful translations and exact errors.
Prepare retains the existing root objects. Six new native specs additionally
check canonical/raw-view synchronization, positional legacy adapters and hash
consistency. Existing parser assertions retain their name/text expectations via
the new token/wrapper readers and have stronger type/identity coverage.

The shared runtime matrix passes 15 scenarios / 24 parses in each of eight
programs: **192 native parses**, across LALR/IELR and both grammar/generated lexer
modes. Complete hook/recovery traces match six source-generated C programs. All
42 unchanged upstream Code RSpec examples and the ordered declaration oracle pass.
Default and Logos suites each pass **1,361 examples**; lint covers **194 files**.
Build, Alys, canonical inventory and typed reconciliation/worklist pass at their
existing Ruby discovery-only boundaries. Source/dependency pins and Set storage
are unchanged; no deferred resolver lookup audit was performed.

```bash
make spec-grammar-projections
make spec-declarations
make spec-runtime-execution
make lint
make test
make build
make spec-logos
make spec-alys
export PORTING_WORKFLOW=plans/projections-workflow.json
ruby scripts/porting.rb verify --request temp/verify.json
# Preview/apply complete only for the reviewed Code#== policy.
unset PORTING_WORKFLOW
make inventory
```

[Receipt and completion evidence](../receipts/grammar-projections/README.md) bind
the exact implementations and observed data. Fifteen previously missing rows
were reviewed: Code#== was completed after preview; fourteen remain partial.
Three existing partial evaluator/translation rows gained current references and
scope notes. Original TSV decisions/provenance remain unchanged. The main plan
owns the next lexer-token public-contract phase.

Typed reconciliation remains `partial` under Ruby's discovery-only contract.
[The recorded operator mapping](../receipts/grammar-projections/reconciliation.json)
retains the automatic name/owner normalization gap and the actual native Code#==
declaration reviewed by the completion policy. Explicit code/value evidence does
not imply successful automatic callable extraction or whole-class mapping.
