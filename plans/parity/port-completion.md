# Complete-port goal — scoped acceptance under review

Objective requested by the user: complete lrama.cr against the pinned source,
with code gates and commit/sync after each coherent phase. The reference remains
ruby/lrama `v0.8.0-193-g6e5d75d9` (`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).
Progress lives in the canonical SQLite ledger and exported inventory; all
1,982 occurrences are reviewed at revision 2079 (missing 0; 244 ported, 1,449
partial, 248 intentional divergence, 41 skipped) with explicit native boundaries
in [residual API boundaries](residual-api-boundaries.md).

The prior closeout is historical scoped acceptance. Independent review found CLI
argument regressions and has not certified every partial row or residual boundary.
[Current repair and next review](cli-argument-regressions.md) owns the handoff.
The broader goal remains paused; this regression task does not reopen automatic
feature execution beyond the requested review and repairs.

## Exit criteria

- Implement the intended public grammar/frontend/state/report/CLI/runtime capability
  against source-derived tests, with exact complete observable payloads. Do not
  call the port complete because native regression tests or discovery pass.
- Review remaining in-scope missing/partial behavior by feature area. Resolve valid
  supported-input gaps; document deliberate Crystal/backend boundaries with rationale
  and evidence. Namespace/doc/example inventory occurrences need accurate reviewed
  mappings, not manufactured behavioral Reds or blanket status changes.
- Keep new ported claims backed by real Porting verification/completion, and retain
  source-only Ruby discovery limits separately from runtime observations. Source
  provider warnings do not substitute for direct upstream test execution.
- Run the full unchanged upstream suite and the native suites, both frontend and
  generated lexer modes, CLI/report diagnostics, generated execution and state
  regressions. Qualify installation/build from a fresh checkout and update public
  status/documentation to the capability actually delivered.
- No unexplained in-scope API/behavior gap may be hidden behind a broad typed-domain
  note. Existing C-to-Crystal generated language choices remain explicit and require
  equivalent observable execution, not false generated-text equivalence.

## Ordered capability work

1. [Integer-token values](integer-token-values.md), complete: canonical integer storage,
   lexer decoding, numeric declarations/diagnostics and generated execution.
2. [Declaration syntax errors](declaration-syntax-errors.md), complete: strict shared
   declaration intake, expected arguments and EOF diagnostics, then nested consumers.
3. [Raw token metadata/reference marking](token-reference-metadata.md), complete: start with source Base#referred on a fresh
   token (nil), then mutation and derived/midrule reference marking. Preserve native
   Boolean convenience readers without replacing the source's observable value.
4. [Remaining public rule projections](rule-code-projections.md), complete: begin with source Rule#translated_code and its
   source Code::RuleAction counterpart; reconcile diagram/action query capability,
   tags, source sites and generated execution together.
5. [Declared semantic value types](semantic-value-types.md), complete: real user-defined
   AST values through tokens, stacks, reductions and both lexer modes.
6. [Sparse rule construction/query contracts](sparse-rule-contracts.md), complete:
   omitted/nil versus explicit RHS arrays, identity, guarded lowering and consumers.
7. [Counterexample paths/derivations](counterexample-contracts.md), complete: nil path
   constructor/readers, identity, cached derivations and complete search/report payloads.
8. [CLI define/input lifecycle](cli-lifecycle-contracts.md), complete: canonical
   nullable defines, literal values, option/input ownership, CLI/report behavior
   and generated LALR/IELR execution qualified in both frontends.
9. [CLI command/reporter/tracer public contracts](cli-report-api-contracts.md),
   complete: source-shaped Command workflow, Logger contracts, Reporter/Tracer
   keyword/option routing, public sub-tracers, scoped completion and explicit
   profile/header/C-output/error boundaries.
10. [Full acceptance and ledger closeout](full-acceptance-closeout.md), complete:
    all residual rows reviewed/classified, stale example parser and audit/location
    scripts fixed, full upstream/native/integration/sample/clean-clone gates
    recorded, and public docs updated to the delivered scope.

At activation each phase gets its concrete failing contract and observable exit
checks before behavior changes. The source resolver selection re-audit remains
behind current frontend priorities; unresolved resolver behavior must be resolved
or explicitly reviewed before overall goal completion. Do not stop after a helper
fix: finish the active capability, gates, parity, next steps and commit/sync.
