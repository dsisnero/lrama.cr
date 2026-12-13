# Phase 1 — Grammar diagnostics and CLI warning behavior — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Completed 2026-12-12. Scope/exit criteria: [feature phases](feature-phases.md).
Next group: [generated semantic/runtime behavior](feature-phases.md#phase-2--generated-parser-semantic-and-runtime-behavior-active).

## Delivered capability

All eight supported warning components now have current source behavior evidence
through their library APIs and shared dispatcher. Existing token, mixed-reference,
implicit-empty and conflict evidence is retained; NameConflicts, RedefinedRules,
Required and UselessPrecedence are covered as one integrated diagnostics group.

- NameConflicts collects terminal names/aliases and nonterminal names, checking
  definitions in source order. Each colliding definition warns, including repeated
  definitions; this intentionally preserves duplicates. Logger receives no extra
  warning prefix. Its native collector/check loop implements the source's private
  collector/check helpers without requiring matching helper decomposition.
- Parameterized Rule uses Crystal's `to_s(io)` protocol, so both direct conversion
  and interpolation produce `foo(X, Y)` rather than an object address. Redefined
  definitions preserve resolver order; distinct arities remain overloads.
- Required defaults to disabled, accepts ignored compatibility keywords, and
  warns once when enabled even for repeated %require directives. Unused precedence
  diagnostics reflect final LALR/IELR use and current symbol names, in source order.
- The dispatcher preserves all component messages, formatting and order. Only
  token redeclarations ignore the general warning flag. Repeated calls reset
  per-call history without modifying prepared diagnostic inputs.
- CLI definitions and locations reach GrammarParser before node evaluation;
  grammar %define directives retain source precedence over CLI defaults. Long
  --define=NAME=VALUE now parses correctly. Native option dictionaries are copied
  rather than mutated by grammar evaluation; Ruby aliases its input Hash.
- Validation precedes generation/warnings. Invalid grammars and failed %expect
  preserve existing output and suppress the later warning pass. Generation now
  renders to memory before writing, matching source's buffered workflow and
  preserving an existing parser if template rendering fails. Warnings run after
  successful rendering and do not prevent executable output.

## Integrated acceptance evidence

`make spec-diagnostics` runs the following without filtering messages or rendered
output and without substituting native C output for Crystal execution:

- 106 full library observations: 26 grammars × LALR/IELR × warning flags, plus
  two synthetic terminal-alias cases. Compare component-by-component raw calls,
  complete dispatcher calls/rendered bytes, definition/redefinition strings,
  precedence metadata/use, component concatenation, repeated calls and unchanged
  snapshots. Cases cover clean grammars, collisions/no collisions, multiple and
  interleaved definitions, arity overloads, %require, used/unused precedence,
  individual warnings and an all-component combined diagnostic stream.
- 34 real source CLI workflows compare exact status, stdout, stderr and whether
  an existing output was replaced with successful native CLI calls. Include
  default/-W/--warnings/repeated flags, stdlib collisions, short/long CLI defines,
  final IELR expectations, directive override, locations, syntax/parameter/arity
  failures and suppression of warnings after failed validation. Generated source
  contents differ intentionally (C versus Crystal); replacement status is compared.
- A native combined-warning grammar checks exact stderr and generated source
  equality between grammar frontends, then runs four compiled programs across
  frontend/generated-lexer combinations, each with empty and numeric input.
  Expected values are 0 and 14; both parses return 0. The warning fixture was
  captured from the source grammar after replacing only the native %lexer block
  with same-line-count comments; original diagnostic spans/text are preserved.
- 127 new native examples cover source-derived exact messages, all-component
  combinations, alias collection, Required compatibility/defaults, seeded grammar
  options, long defines and native error/failed-render output preservation. The
  initial 13 examples had five failures; one NameConflicts-focused case was then
  isolated from its unrelated S/R warning. The aggregate corpus retains full output.
- All unchanged source warning specs pass: 45 examples. Tests use installed mise
  Ruby/RSpec, isolated Git configuration and `RUBYLIB=lib:spec`. The locked full
  bundle remains unavailable. The integration prefers installed mise Ruby when
  available (override RUBY) so unrelated broken Homebrew gem notices do not enter
  source child-process stderr. No warning output is normalized away.

## Gates and inventory scope

Lint (188 files), default/Logos specs (1,304 each), regex inventory, build,
generated Logos contracts and Alys pass. Existing conflict, parameter,
declaration, token, mixed-reference and implicit-empty paired integrations pass,
including their generated executions. Source submodules, dependency pins, regex
IDs, shared location formatting and state algorithms are unchanged.
Concurrent verification initially raced on an ECR cached-object rename and one
Alys trace ended early; Alys and affected integrations pass on sequential reruns.
Use sequential integration targets with the shared compiler cache.

Aggregate Warnings class/constructor/dispatcher and remaining component rows now
have ported evidence for typed native warning APIs. Command workflow, option
parsing and parser initialization remain partial: this phase proves diagnostic
options/workflows, not all reports/traces/debug options or Ruby API surfaces.
Parameterized Rule display has ported evidence; broader Rule/resolver claims are
unchanged. Existing regex owner IDs are retained and helper replacements mapped.

## Explicit native boundaries

Native parsers emit Crystal, not source C. Native CLI returns status 1 and routes
exceptions to the supplied error stream; invalid-option help/error formatting and
missing-template messages follow native libraries and are asserted separately,
not claimed byte-identical to Ruby. Source library conflict validation exits;
native library validation raises ConflictError (existing documented boundary).
Bool flags, supported parsed inputs and native numeric/API domains remain the
scope. Manually malformed builders/nil symbols, collection freezing, debug/trace
semantics and wider Ruby argument domains are not closed by this phase.

These boundaries are recorded rather than hidden by comparison normalization.
The integrated diagnostics capability and shared phase exit criteria are complete;
remaining runtime execution work starts as Phase 2, not another warning subtask.
