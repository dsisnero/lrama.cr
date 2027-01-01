# Queued U0: current-source type declaration registry

Work in `temp/vendor-main-update` on `chore/vendor-main-update`; root ergonomics
mirrors documentation only. Source stays frozen at `15a5a018`; canonical vendor/
export remain `6e5d75d`. Preserve the root shared store and original stash.

1. Establish fresh baselines per AGENTS. First actionable Red: observe the actual
   frozen source parsing two tagged `%type` declarations for the same symbol.
   `Grammar#add_type` now raises `%type redeclaration for NAME` with both current
   and previous declaration sites; native currently appends both records. Add an
   exact source-backed normal test before changing behavior, with an untagged
   follow-up control (source ignores it after a tagged declaration).
2. Read current `grammar.rb#add_type`, the nearest type/declaration specs, parser
   evaluation, and `grammar/symbols/resolver.rb#fill_nterm_type`. Preserve source
   ordering, identity/location provenance and `%type`/`%nterm` interaction. Keep
   source-only/retired APIs and native numeric/locationless-ID boundaries explicit.
3. Expand tagged/untagged duplicates, repeated/mixed directives, distinct names,
   tags, aliases, spans and both frontends; check API/error/CLI status, exact stderr,
   owned-input closure and unchanged existing output/report files on failures.
4. Migrate only the affected precise old-pin type-registry expectations after Green;
   preserve unrelated identity/mutation, parameter/inline and native action/unit
   controls. Run full normal/default/Logos, source/native diagnostic/metadata,
   generated/runtime, lifecycle and typed inline/stdlib/unit acceptance plus real
   isolated inventory/build. No class-wide completion follows from helper tests.
5. Reverify the seven bounded rehearsal contracts as global inputs change; add real
   reviewed policies, then verify/complete/export/audit through Porting. Review,
   commit/rebase/push and verify clean synchronization. Remaining U0 assessment,
   canonical migration and main→core→ergonomics acceptance still precede E2.
