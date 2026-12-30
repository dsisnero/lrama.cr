# Next U0: current-source metadata and diagnostics contracts

Frozen target `15a5a018`; canonical pin remains `6e5d75d`. The
[identity rehearsal](../../receipts/vendor-identities/README.md) preserves 142
identity decisions but certifies none of the 334 stale rows. Do not publish its
export or infer acceptance from the 4,052-row structural audit.

1. First actionable Red: pair `Grammar::Type` default/explicit location and parsed
   `%type`/`%nterm` locations against actual frozen source. Source `grammar/type.rb`
   adds optional `location:`; native currently has no field. Preserve equality's
   existing id/tag contract; wire parser consumers rather than adding a getter alone.
2. Pair `Tracer::OnlyExplicitRules#trace` for productive, nonproductive and derived
   midrule rules. Source now tests `!rule.original_rule`; native tests a nonempty
   FIRST set, which omits nonproductive explicit rules. Include real trace CLI output.
3. Continue the affected-contract review: source `Warnings` adds warning options,
   counterexample notes/output, inline diagnostics and explicit-empty suppression;
   source Digraph changes identity handling and adds a separate bitmap API. Native
   Hash/width boundaries and new source-only APIs need explicit assessment, not
   automatic completion or forced identity mappings.
4. Add focused source-backed assertions before implementation, record actual
   behavioral Red/Green, expand coverage and promote repaired tests into normal
   gates. Run default/Logos, source trace/report and warning checks, real generated
   native consumers, typed inline/stdlib/unit-policy controls and isolated inventory.
5. Establish reviewed current policies for affected historical claims, verify and
   complete only supported contracts through real Porting. Retain explicit partial
   and native boundaries; all additions and remaining Git/context changes still
   require assessment. Target audit has 35 source-provider report failures versus
   17 at the old pin; assess that boundary without counting them as executed tests.
   Canonical migration/main acceptance and main → core →
   ergonomics follow only after U0's whole checklist passes. E2 remains paused.
