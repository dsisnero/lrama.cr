# Queued U0: located inline-recursion diagnostics

Work in `temp/vendor-main-update` on `chore/vendor-main-update`, relative to the
root ergonomics checkout. Normative source remains frozen at `15a5a018`; canonical
vendor/export remain at `6e5d75d`. Root mirrors documentation only; preserve its
shared store/export mismatch and original stash.

1. Establish fresh baselines per AGENTS. First actionable Red: port the exact
   `injected-cycle` observation in
   `spec/fixtures/vendor/parameter_errors/registry-current.jsonl` to a normal
   diagnostic/CLI spec. Native currently rejects with `Recursive inline rule: spin`;
   current source reports `Recursive inline definition detected: spin -> spin.`
   with the definition's full call-site caret. Regenerate the source observation
   with `scripts/audit/parameterized_registry.rb SOURCE --outcomes` first.
2. Read current `grammar.rb` inline validation, `grammar/inline/resolver.rb` and
   their nearest tests, then the native validation/expansion callers. Preserve
   rejection and runtime behavior while carrying the actual location and cycle
   path; do not substitute a guessed call site or weaken the retained control.
3. Expand direct/indirect, nested, higher-order and shadowed-definition cycles,
   plus nonrecursive controls, both frontends and exact CLI/file/IO lifecycle.
   Keep the existing 200-symbol growing-instantiation limit and supported native
   domains explicit. Budget/limit rejection does not prove an expansion unreachable.
4. After Green remove only the named `injected-cycle` expectation adapter, retaining
   all old registry identity/mutation/cache and native action/unit controls. Run
   normal/default/Logos, warning/error/metadata, generated/runtime, parameter/
   lifecycle and typed inline/stdlib/unit gates; real isolated inventory must pass.
5. Reverify the six bounded rehearsal contracts as global inputs change. Add real
   policies only for reviewed behavior; use real Porting revision-checked mutations,
   export and audit. Review/commit/rebase/push and verify clean synchronization.
   Remaining U0 assessment, canonical migration and main→core→ergonomics merges
   still precede E2. Do not reset or migrate the root shared ledger.
