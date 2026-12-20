# Parameterized rule declaration contracts (queued)

Next after [auxiliary-code projections](auxiliary-code-projections.md). Follow
[the required feature loop](../../AGENTS.md#required-feature-loop); this queued
scope does not reopen symbol resolver lookup or completed reference isolation.

## First actionable regression

Read `lrama/lib/lrama/grammar/parameterized/rule.rb`, the corresponding native
class, declaration evaluation and the nearest upstream specs. The source accepts
`is_inline:` as a constructor keyword; the native constructor currently names its
Boolean argument `inline`. Add a source-backed regression constructing a fully
typed rule with `is_inline: true` and asserting `inline?`, tag and field identity.
Run it before changing behavior and record the unsupported-keyword failure.
Retain the existing native positional/keyword compatibility decision explicitly.

## Integrated scope and observable exits

Characterize name/display, parameter/RHS ownership, captured required-parameter
count, optional tag and inline flag through direct and parsed declarations. Cover
public RHS field defaults/mutation as needed by those consumers, preserving
existing action/binding isolation rather than reopening its reference algorithm.
Integrate the supported constructor contract with normal and inline declaration
lowering and generated execution; retain Ruby class/module and numeric boundaries.

The first Red must become Green. Complete paired observations must agree in both
frontends, and affected ordinary/inline parameterized grammars must generate and
execute with both generated lexers. Run lint, both suites, inventory and affected
parameter/declaration/lowering/runtime gates. Record real commands, full scoped
outputs, native bounds and exact receipts for new claims. Refresh parity and an
actionable next phase, then commit/pull/rebase/push and confirm clean sync.
