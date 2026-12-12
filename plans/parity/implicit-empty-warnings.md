# Implicit-empty warning diagnostics — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Completed 2026-12-12. Previous: [mixed warnings](mixed-reference-warnings.md).
Follow-on group: [grammar diagnostics and CLI warning behavior](feature-phases.md#phase-1--grammar-diagnostics-and-cli-warning-behavior-active).

## Behavior and implementation

`Warnings::ImplicitEmpty` now reports the original builder LHS name/location
with highlighted source text, matching `generate_error_message(...).chomp`.
Logger receives no embedded `warning:` prefix or final newline; its rendered
output has exactly one prefix and one final newline. The shared location
formatter is unchanged. The general warning flag still gates all work.

Selection remains `builder.rhs.empty?`, not lowered Rule emptiness or nullability.
Explicit %empty retains an Empty node and suppresses this warning. A trailing
action alone is removed from RHS by complete_input and does warn; two actions
retain a midrule Action node and do not. Nullable-symbol references and generated
empty parameterized alternatives do not make their original builder empty.
Alternative order and original LHS location are preserved, including repeated
warnings on different empty alternatives of the same production.

Parsed/prepared builder provenance, grammar lowering, symbols and runtime output
are unchanged. Native builders permit absent metadata during manual construction;
the warning raises explicit missing-LHS/location errors for invalid empty builders.
No malformed builder exception parity claim is made. Parsed valid inputs provide
both fields, including when the warning runs before preparation.

## Evidence

- The two unchanged upstream-derived flag cases assert exact rendered output.
  Twenty additional parsed fixtures with each flag cover bare/commented/line
  commented empties, explicit %empty, symbols, nullable references, action-only
  and midrule actions, alternatives, multiple LHS names, LHS aliases, tabs,
  multibyte prefixes, CRLF, split LHS lines, %prec and parameterized expansion.
  Initially 14 failures among 42 examples; all pass after the fix.
- One repeated-invocation/ownership case and two complete CLI stderr/status/
  stdout/generation cases bring the new native total to 45. The existing warning
  spec now asserts full correct output instead of accepting a doubled prefix.
- `make spec-empty-warnings`: 80 complete observations match Ruby in both
  frontends: 20 grammars × parsed/prepared × flags. Compare raw logger messages
  and every rendered byte, original builder names/aliases/lines/spans, RHS node
  classes, trailing actions, lowered Rule comments/IDs/origins, repeat behavior
  and unchanged builder snapshots. Prepared dispatcher messages/output are also
  compared unfiltered. A combined case proves token, conflict, empty and mixed
  diagnostics retain source order and flag behavior.
- The same target verifies exact generation stderr and identical generated source
  across frontends, then executes all four frontend/generated-lexer combinations
  for a supported action-only empty production (semantic value 7, parse status 0).
- Unchanged focused upstream `warnings/implicit_empty_spec.rb` passes two examples
  with installed mise Ruby/RSpec, `RUBYLIB=lib:spec` and isolated Git configuration.
  The locked full source bundle remains unavailable; this is focused evidence.

## Gates and boundaries

Lint (186 files), default/Logos specs (1,177 each), build, generated Logos
integration, Alys and regex inventory pass. Token and mixed-reference paired
regressions, including their generated executions, pass. Source checkouts,
dependency pins, shared formatters, builder semantics and discovery vocabulary
are unchanged. Parser errors and malformed builder inputs are outside this slice.

The component class/constructor/warn rows are ported, retaining regex owner IDs.
Aggregate Warnings constructor/dispatcher rows stay partial; NameConflicts still
embeds an extra warning prefix and remaining components need current evidence.
No full Warnings/CLI parity or source C-output claim is made.
