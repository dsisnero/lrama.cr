# Public rule code projections (complete)

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Complete-port goal remains active.

## Source contract and Red/Green

`lrama/lib/lrama/grammar/rule.rb:84-90,126-129` supplies diagram and action
projections. Code::RuleAction already existed natively, but lacked grammar context
and source default-int handling. The first Red records the absent public
translated_code method. After the nil path passed, the next Red recorded two
failed assertions plus one translation error for no-union and zero-index cases.
A separate Red records the missing grammar constructor keyword. The diagram Red
records the absent to_diagrams API; the consumer Red records native linked rendering
ignoring a supported override. Source emits CUSTOM while preserving RHS NUM.

All eleven focused cases now pass. Run:
`CRYSTAL_CACHE_DIR=.crystal-cache/flags-spec crystal spec spec/rule_code_projections_spec.cr`.
Tag-cast/compiler and namespace-aware SVG decoder setup corrections are not Reds.

## Behavior and exact shared observations

Rule#translated_code returns nil without code, otherwise delegates to the existing
C-style translator with live grammar context. No-union semantic values use
(yyval)/(yyvsp[index]); zero-index values never infer tags from the final RHS
symbol. Explicit tags, original/midrule offsets, named/positional/location/index
references, protected Unicode/comments/quotes and complete error messages agree
with source. Constructor delegates preserve token/reference identity and equality;
changing the original grammar union is observed by an already-created translator.
The native three-argument constructor remains a strict compatibility extension.

Rule#to_diagrams creates Skip or ordered Sequence/Terminal/NonTerminal snapshots.
Their source to_s and child_nodes data agree, including RHS replacement independence.
Native SVG rendering uses those snapshots. Linked sections now duplicate each rule,
filter synthetic action symbols on that duplicate, and dispatch to_diagrams just
as source does, preserving supported overrides and original RHS identity. The source
private rhs_to_diagram helper is implemented by the native public factory's mapping;
no separate Ruby private callable is invented.

The paired collector compares 104 records: twenty grammar cases each have prepared
and post-LALR/IELR rule/query/delegate/translation/tree snapshots and two complete
selected state graphs, plus live-context, RHS replacement and override records.
The upstream thirteen-rule Code spec grammar is included unchanged as fixture data.
Graphs retain ordered kernels/closure/transitions/reductions/lookaheads/defaults;
query payloads retain raw/resolved metadata and read-only checks.

## Execution and boundaries

Seven source and fourteen native-projected C action programs compare complete
emitted C text and execute scalar, zero, empty, typed-zero, derived/original-rule
and location/index values. Four source C and sixteen generated Crystal parses
execute default integer (13), nested zero context (10), empty context (7) and
index arithmetic (2), all status 0. Generator Crystal translation remains separate
from the public C-style projection; output-language text equality is not claimed.

Thirty-one complete per-language exception records preserve RuntimeError versus
native Exception. Eleven complete renderer records preserve external
RailroadDiagrams classes/SVG versus native snapshot classes/SVG, including namespaces,
geometry and all serialized fields. Shared semantic SVG observations do not claim
geometry or the external gem's complete context/format/render_text API. These are
explicit native renderer boundaries, not stripped or normalized equality.

Reference libraries are staged with `scripts/audit/prepare_diagram_verification.rb`
using the installed mise Ruby 4.0.10; railroad_diagrams is pinned to source lock's
1.1.0. Verification argv loads those exact staged railroad/rexml bytes, included
in the input fingerprint. No dependency or source submodule was updated.

## Gates, parity and next

Default/Logos suites pass 1,563 examples, lint passes 210 files; source Code/Grammar/
UserCode RSpec passes 60 examples. Actual current CLI arithmetic smoke generates,
compiles and runs a Crystal parser: 12 + 30 produces result=42/status=0. This is
operational parser generation, not a percentage claim for full source parity.

Nine scoped rows retain partial status, including source class/constructor domains,
external renderer interfaces/geometry, native compatibility constructors and raw
unprepared/default-array behavior. No ported completion is applied. Inventory/typed worklist validates 1,982 rows at
revision 189; the 17 source test-provider report warning baseline is unchanged.
Verification/eligibility passes all three 104-case checks. Final gates,
verification/inventory and integration results are in [the receipt archive](../receipts/rule-code-projections/README.md).

Next: [declared semantic value/AST types](semantic-value-types.md), because the
current primitive-only Runtime::Value limits user-defined AST results. Then
[sparse rule construction/query contracts](sparse-rule-contracts.md) address nil
constructor arrays before the remaining state/report/CLI closeout.
