# Token redeclaration warnings — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Previous: [generated reduction actions](generated-reduction-actions.md).

## Intake

Source `Warnings::TokenRedeclarations` walks ordered TokenDecl nodes and reports
repeated names with current/first declaration spans, repeated literal strings,
and multiple literal strings on the same token name. Its dispatcher runs this
warning before conflicts and independently of the general warnings flag. Native
Grammar already retains ordered declaration nodes/token spans, but native
`warnings.cr` has no TokenRedeclarations component or dispatch call.

## Ordered next work

1. Run AGENTS.md's resume gates. Read source `warnings/token_redeclarations.rb`,
   its dispatcher and `spec/lrama/warnings_spec.rb`'s initial token cases. Inspect
   native Grammar nodes, TokenDecl token IDs/aliases/locations and Logger formatting
   before creating another metadata model. Keep terminal-resolution evidence intact.
2. Port source cases first: single declaration, repeated name, repeated identical
   alias and changed alias. Cover three declarations, declarations within a block,
   first-declaration anchoring, ordered diagnostics and disabled general warnings.
   Native declaration/parser location boundaries must be explicit.
3. Implement the component and dispatcher placement using existing nodes. Preserve
   source resolution/prepare behavior; warnings do not replace semantic errors or
   reassign symbols. Compare complete message text and spans in both frontends.
4. Verify library logger routing and CLI warning emission/order with successful
   generation and the general warnings flag off/on. Retain declaration/terminal,
   quoting/directive and state warning regression evidence as relevant.
5. Run lint, test, inventory, build, spec-logos and spec-alys; update actual warning
   ledger rows and plans, commit, pull with rebase, push and verify status.

After this slice, mixed-reference warnings and richer IELR reporting remain in
CLI/reporting order. Annotation text formatting/setter boundaries remain explicit
in the [state closeout](state-analysis-closeout.md). Source Context C enums/header
paths are native-target decisions, not a request to emit C. No resolver re-audit,
source/dependency pin changes or discovery-vocabulary migration is included.
