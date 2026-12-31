# Queued U0: located parameterized-rule errors

Normative source `15a5a018`; canonical pin remains `6e5d75d`. This packet is
next after warning acceptance, before applying the full migration or forward merges.
Implementation workspace: `temp/vendor-main-update` on `chore/vendor-main-update`,
relative to the ergonomics checkout. Root mirrors documentation only. Establish
the root/isolated baselines per AGENTS; preserve the root store/export mismatch.
Use the existing isolated canonical inventory and real reviewed rehearsal store
(`temp/identity-review/reviewed-project` inside the clone), never reset the root store.

1. First actionable Red: port the exact frozen-source observations named
   `undefined-parameterized` and `wrong-arity` in
   `spec/fixtures/vendor/warnings/diagnostics-cli.jsonl` into normal CLI specs.
   Regenerate them with `scripts/audit/diagnostics_cli.rb` against the frozen
   checkout first. Native currently emits only unlocated messages; source includes
   the complete call-site caret and, for arity, expected/given counts.
2. Read current `grammar/parameterized/resolver.rb`, its nearest specs, and native
   resolver/binding callers. Carry actual call-site metadata through nested and
   suffix invocations; preserve alias/tag/stdlib and typed-inline behavior.
   Keep numeric and unsupported vendor API boundaries explicit.
3. Expand missing-rule/arity cases across ordinary, nested, inline and parameterized
   calls, aliases, repeated arguments, zero arguments and both frontends. Validate
   failure status, exact stderr, IO ownership and unchanged existing output files.
4. Remove only the two documented old-pin CLI expectation adapters after Green.
   Revalidate full warning/diagnostic, frontend/generated/runtime, parameter/lifecycle
   and typed-stdlib/unit gates. Reverify the five current bounded rehearsal contracts
   as their global input fingerprints change. Add real policies only for reviewed
   contracts; update/export through real Porting, never edit statuses.
5. Refresh canonical plan/evidence, review/commit/rebase/push and verify clean sync.
   U0's 418 changed/257 retired/2,327 added assessment, remaining stale claims and
   complete main migration/acceptance still precede main→core→ergonomics merges.
