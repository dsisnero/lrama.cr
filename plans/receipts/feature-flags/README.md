# Bare feature flags and location inference evidence

Against ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

`red-readers.txt` records the missing source bare reader compile failure.
`red-consumers.txt` records three behavioral failures after the readers existed:
predicate overrides still drove native library loading, warning dispatch and
generated location support. `green.txt` retains all eight passing focused specs.
Commands: `crystal spec spec/grammar_feature_flags_spec.cr` with the repository
cache. The Makefile cache probe separately records its ignored override before
and honored override after conditional default assignment; see the phase plan.

`verify.json` records 27 collected/executed/passed source and compiled native
observations. Both collectors compare every complete JSON row with the source
oracle before reporting counts. `complete-preview.json`, `complete.json` and
eligible `check.json` cover only the typed `Grammar#set_locations` contract.
`effective-config.json` retains actual tools, input closure, policy and profile.
Root Grammar stays partial, reference-query scope stays partial, and the imported
Required warning claim retains historical status with new scoped evidence.

The separate generated-execution archive preserves full matched stdout for
three source C parsers and twelve native parses across both frontend and generated
lexer modes. CLI results preserve full exit/stdout/stderr/output-presence values
and explicit language-specific location projections for nine cases per frontend.
Those acceptance checks are excluded from direct receipt counts. C fixture token
columns use the native runtime's one-based convention; no output normalization or
span assertion weakening is used. Whole C/Crystal generated text is not equated.

Reconciliation retains the real typed native method and the tooling's source-only
Ruby mapping limit. Bare accessors have no standalone discovered method IDs;
the inference method's manual mapping is reviewed at its Bool/typed rule boundary.
[Capability, gates, bounds and next phase](../../parity/grammar-feature-flags.md).
Archived receipts retain the original project identity; fresh stores must reverify.

Cache probe reproduction (create the small file under `temp/`):

```make
print-flags-cache:
	@printf '%s\n' "$(CRYSTAL_CACHE_DIR)"
```

```bash
CRYSTAL_CACHE_DIR="$PWD/.crystal-cache/flags-explicit-cache" \
  make -s -f Makefile -f temp/feature-flags/cache-probe.mk print-flags-cache
```

The recorded Red prints the shared default; Green prints the supplied path.
