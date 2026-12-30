# Next U0: current-source warning options and explicit-empty diagnostics

Frozen source `15a5a018`; canonical pin remains `6e5d75d`. Type construction and
prepared explicit tracing have [bounded qualification](../../receipts/vendor-current/README.md).
The rehearsal has two current contracts and 332 pending stale claims; U0 is open.

1. First actionable Red: pair `Warnings::ImplicitEmpty.new(logger, true).warn(grammar)`
   for `%%\nstart: %empty;\n` and `%%\nstart: ;\n` against the actual frozen source.
   Source checks `builder.explicit_empty`; native currently warns for both. Expect
   the explicit form's diagnostic mismatch while the implicit control passes, not
   a constructor/compiler setup failure. Read `warnings/implicit_empty.rb`, its
   nearest source specs, `parser.y` and rule-builder explicit-empty provenance.
2. Carry the directive through parsed nodes/builders into real warning and CLI output;
   do not merely filter message text. Then qualify `Warnings`' optional options hash,
   conflict notes/counterexamples and token-redeclaration suppression. Read current
   `option_parser.rb#validate_warning`, `warnings.rb`, `warnings/conflicts.rb` and
   their specs; preserve source option order/aliases and existing native boundaries.
3. Include inline-midrule/ignored-directive warnings where supported. Keep new source
   features without native implementations explicit. No automatic completion follows
   from a source identity, successful migration or a source-only provider report.
4. Record actual source-backed Red/Green, expand and promote repaired tests into normal
   suites, run default/Logos plus real warning/report/CLI and generated consumers,
   typed inline/stdlib/unit-policy and isolated inventory gates. Preserve assertions;
   document any intentional source-version expectation changes with actual source output.
5. Extend reviewed policies and use real Porting verify/complete/export in the isolated
   rehearsal. Source/target/profile changes can stale the two existing receipts:
   reverify them rather than reporting an old certified count. Keep canonical vendor,
   export, root shared store and stash intact until full U0 acceptance and main migration.
