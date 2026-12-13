# Upstream transition and current-contract revalidation

## Where we are

- **Baseline transition:** complete. The vendor is pinned to
  `6e5d75d9679195e0973e87b7d0736da0dfb6549c`
  (`v0.8.0-193-g6e5d75d9`, master observed 2026-11-28).
- **Current work:** revalidate changed contracts before further porting. This
  checkpoint does not implement the new grammar architecture or claim full parity.
- **First feature:** complete — [current Precedence contract](precedence-current.md).
  [Symbol::Id/Type](symbol-id-type.md) and [Counter](counter-bounds.md) are also
  complete. [RHS nodes/actions](grammar-nodes-actions.md) are now integrated;
  [Rule identity/location lowering](rule-lowering.md) is also complete; next
  is [declaration nodes/evaluation](declaration-evaluation.md).
- **Then:** Symbol::Id/Type domains, Counter bounds, grammar nodes/actions, state
  analysis, and CLI/reporting. The main plan owns the live order.

## Transition evidence

Old pin: `b5eba1e35c19ad0911b486fe31acf16f4217b7da`
(`v0.7.1-11-gb5eba1e`). Old host checkpoint: `4efdafa`.

The delta has 205 commits and 214 changed files. It is an intake audit of changed
files, previously reviewed rows, and focused contracts, not a behavioral audit of
every commit. Exact reports live in [upstream-6e5d75d/](upstream-6e5d75d/):

- [Summary](upstream-6e5d75d/summary.json) and
  [changed files](upstream-6e5d75d/changed-files.tsv).
- [Reviewed rows](upstream-6e5d75d/reviewed-rows.tsv): every one of the 43 old
  non-missing rows is accounted for, plus the newly explicit Precedence initializer.
- [Retired IDs](upstream-6e5d75d/retired-ids.tsv): all 41 old IDs absent from the
  new vocabulary, with replacements where reviewed. These are not all deletions
  of behavior: two usage IDs shifted regex owners and one action method changed.
- [New unmapped IDs](upstream-6e5d75d/new-unmapped-ids.tsv): 273 new IDs without an
  old mapping. There are 276 raw added IDs including the three mapped replacements.
- [Tooling limits](upstream-6e5d75d/tooling-limits.json).
- [Transition Ruby probe](upstream-6e5d75d/declaration-ruby.txt) and
  [transition native probe](upstream-6e5d75d/declaration-crystal.txt), with
  [expected differences](upstream-6e5d75d/probe-differences.json).
- [Old curated ledger and probe archive](baselines/b5eba1e/README.md).

At transition, the regex manifests contained 1,294 declarations and 453 discovered test
rows. The transition ledger had nine ported, 29 partial, six intentional-divergence,
and 1,250 unaudited/missing rows. Counts are not completion percentages.

### Evidence carried forward

- Four Reference rows retain ported status: their source file is unchanged and
  shared mutation/value probes still agree.
- Five Precedence usage methods retain ported status: their bodies are unchanged
  and usage probes agree. Two IDs were rebased within the same file using unique
  method names and source review, not a global bare-name join.
- Four Type rows are downgraded from ported to partial because the identifier/tag
  domain changed. A parameterized Rhs row is mapped to `resolve_action` and
  downgraded to partial; basic `$X` to `NUM` renaming agrees, while the node API
  remains unported.
- Bitmap's six Set-representation divergences remain explicit. Positive-domain
  conversion agrees; new `Bitmap.any?` remains unaudited/missing.
- Changed files with old partial evidence stay partial with a re-audit note.
  Historical optional constructors/Struct assumptions are not current signoff.

Canonical manifests have one current baseline each. Their old generated snapshots
are recoverable from Git; no ledger was regenerated over manual decisions.
Only two upstream files were deleted, both InstantiateRule code/signature files.
The `integration/ielr.y` fixture read by two native specs is byte-identical across
pins, so no fixture relocation or assertion changes were needed.

## First next feature — current Precedence contract

**Complete.** The following is the original intake checklist; current results and
retired-expectation provenance live in [the feature record](precedence-current.md).

Read `lrama/lib/lrama/grammar/precedence.rb` and current grammar/diagnostic callers.
It is an ordinary class, not a Struct. `type:`, `symbol:`, `precedence:`, and
`lineno:` are required keywords; `s_value` is absent. Usage semantics are unchanged.

Native code currently accepts no-argument/rank-only construction and retains
`s_value`. Existing tests intentionally preserve the old baseline's behavior;
the paired probe now exposes these differences instead of failing on an invalid
Ruby constructor.

1. Characterize required/missing keywords and the four writers against the new
   Ruby class. Add current-contract tests before changing native construction.
2. Inspect `src/lrama/grammar/precedence.cr`, `src/lrama/grammar.cr`,
   `src/lrama/warnings/useless_precedence.cr`, and precedence reporting. Replace
   obsolete metadata-derived diagnostics with symbol-derived text as upstream does.
3. Decide whether any native positional convenience API is retained explicitly;
   do not silently advertise it as Ruby parity. Retire superseded old-baseline
   expectations with provenance and add new oracle-backed assertions; do not
   weaken assertions to fit the implementation.
4. Keep the five usage methods, Reference sharing, normal conflict resolution,
   diagnostics, and report goldens passing. Update the three class/namespace rows
   and the new initializer row only as evidence justifies.

The [metadata page](precedence-metadata.md) is an archived b5eba1e feature record,
not the implementation contract for this pin.

## Ordered subsequent areas

1. **Symbol::Id and Type:** complete — [contract and integration evidence](symbol-id-type.md).
   Broader resolver/AST behavior remains in the following grammar-node area.
2. **Counter bounds:** complete — [integer contract and checked ID adapters](counter-bounds.md).
3. **Grammar nodes/actions:** [RHS/action integration is complete](grammar-nodes-actions.md);
   [raw Rule lowering](rule-lowering.md), [declarations](declaration-evaluation.md),
   [terminal resolution](terminal-resolution.md) and [character codes](character-codes.md)
   and [precedence normalization](precedence-normalization.md) are complete at their
   scoped boundaries. [Plural generated params](generator-params.md) is complete
   for the native target; [quoted aliases/tags](lexer-strings-tags.md) is complete.
   [Action reference isolation](action-reference-quoting.md) is complete at its
   scope; [action-body literal/comment lexing](action-body-lexing.md) is complete
   in supported modes. [Lexer trivia/lookahead](lexer-trivia.md) is complete. The following is historical intake context: upstream adds `Grammar::Node` declarations and RHS
   wrappers; removes `Lexer::Token::InstantiateRule`; changes Binding, RuleBuilder,
   inline/parameterized resolvers, lexer, and parser. At intake native already had declaration
   structs, token wrappers, and resolver behavior. Scoped semantic search found
   those paths in `grammar.cr`, `rule_builder.cr`, `rule.cr`, and inline resolver;
   replace/adapt them deliberately instead of installing a second parallel model.
   `resolve_action` returns an Action wrapper carrying code/alias/tag/location.
4. **State analysis:** changed algorithms reconciled at explicit native boundaries;
   see [completed delta closeout](state-analysis-closeout.md) and its carry-forward
   table. This does not establish whole-class parity or close all missing rows.
   [Runtime action-table selection](generated-reduction-actions.md) is also complete;
   the main plan owns the current CLI/reporting queue.
5. **Remaining work:** [integrated grammar diagnostics/CLI warnings](grammar-diagnostics.md)
   are complete. Continue the [feature-sized phases](feature-phases.md): generated
   semantic/runtime behavior, parser analysis reports/IELR visibility, then
   tooling/evidence signoff. Warning
   components and individual helper audits are internal tasks, not phase exits.
   The phase plan owns current order, integrated acceptance and completion; this
   list preserves upgrade history. C output remains outside the native target.

## Gates and reproduction

The new reference suite passes 803 examples with mise Ruby 4.0.10 and the updated
bundle. Isolate Git configuration because its differential tests create temporary
repositories with deliberately short commit messages; a global commit hook caused
one failure in the first unisolated run. No upstream tests were modified.

```bash
(cd lrama && GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 \
  PATH="$HOME/.local/share/mise/installs/ruby/latest/bin:$PATH" bundle exec rspec)
export CRYSTAL_CACHE_DIR="$PWD/.crystal-cache"
PATH="$HOME/.local/share/mise/installs/ruby/latest/bin:$PATH" \
  ruby scripts/audit/declaration_contracts.rb > temp/declaration-ruby.txt
crystal run scripts/audit/declaration_contracts.cr > temp/declaration-crystal.txt
diff -u temp/declaration-ruby.txt temp/declaration-crystal.txt
```

The current probe diff exits 0 after the RHS/action migration. Saved transition
snapshots still show the original constructor, action and Counter differences;
[current action evidence](grammar-nodes-actions.md) compares all outputs without
filtering. These scoped observations do not sign off the whole parser/state model. The
lowering intake preserves the original empty-rule-section parser discrepancy,
now resolved by [declaration/evaluation](declaration-evaluation.md).

Use `make lint`, `make test`, `make inventory`, `make build`, `make spec-logos`,
`make spec-alys`, `make spec-actions`, and `make spec-lowering` for the host gates. Keep `shard.override.yml` and the codespan
pin; this vendor transition does not update Crystal dependencies.

## Separate tooling limitation

The [2026-12-03 discovery recheck](chiasmus-discovery.md) confirms Chiasmus v0.3.4
still emits zero Ruby definition facts despite scanning 182 files. The installed
skill now retains all 195 native `interface` declarations; that filtering defect
is resolved. Native discovery still emits no RSpec `test` rows. Reconciliation
and zero-item completion output remain unusable. Retain regex vocabulary and ID
scope; parser migration is a separately reviewed task.

The first concurrent native gate batch also hit a missing Crystal ECR `macro_run`
cache artifact during generated-lexer compilation. Repeating `make spec-logos`
sequentially passes with the same sources and flags. Run compiler-heavy gates
sequentially when sharing the project cache; this transient cache failure is not
recorded as an upstream behavioral regression.
