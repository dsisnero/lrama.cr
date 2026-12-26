# C2 error-reduction correctness evidence

Phase: [generator correctness C2](../../generator-correctness.md#c2--lac-and-error-reductions-p1-complete).
Reviewed baseline `d94e880`; Ruby lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Pins, inventory rows and vendor
submodules are unchanged.

- [Red](red.txt): `make spec-correctness-c2` fails for both LAC-enabled LALR
  `.y`/`.crg` seed configurations (`a x c` returns status 1/nil with two
  diagnostics instead of status 0/`"c"` with one). Working non-LAC and
  directive-free controls pass. The prior full Red is archived in
  [the handoff receipts](../generator-handoff/c2-full.txt): 24 contract failures
  and 56 passing controls.
- [Green fast](green-fast.txt): six seed configurations pass across `.y`/`.crg`
  and directive controls, with pure-LAC `spec/pslr_lac_spec.cr` passing.
- [Green full](green-full.txt): 80 seed configurations plus 20 interaction/repair
  configurations pass (100 generated programs) across both grammar formats,
  default/Logos grammar builds, both generated lexer backends, LALR/IELR with LAC
  off/on, PSLR with default full LAC, and directive on/off. Assertions retain
  status/result, diagnostic messages, hook/action/reduction order, delivered token
  names, input consumption and the real LAC-enabled marker.

## Implementation

`TableBuilder#on_error_reduce_rules` exports each state's intentional
`on_error_reduce` rule action number (0 when absent), keeping provenance separate
from packed `yydefact` ordinary defaults. `Generator::Crystal::Tables` carries the
array and the generated parser emits `ON_ERROR_REDUCE_RULES`, overriding
`ParserCore#on_error_reduce_rule`.

During parsing, explicit table actions keep ordinary LAC semantics. When a
lookahead has no explicit action and the packed default matches the state's
intentional error-reduction provenance, the parser performs that reduction before
error reporting, then rechecks LAC on the reduced stack. If the lookahead is still
invalid, LAC reports it with canonical expected tokens (for the seed, `expected:
B`) and recovery proceeds. Directive-free controls, ordinary default reductions,
explicit reductions and exploratory parsing callbacks are unchanged.

## Promoted and expanded coverage

Maintained fixtures live in `spec/fixtures/error_reduction_correctness/`; the
promoted runner is `scripts/audit/error_reduction_correctness.py`.
`make spec-error-reduction` runs the full matrix and is a required dependency of
`make spec-crg`; `make spec-correctness-c2` and `make spec-correctness-c2-full`
remain compatible aliases, and `scripts/audit/deferred_correctness.py` delegates
the C2 phase to the promoted runner.

- **Seed:** `grammar.{y,crg}` and `driver.cr` retain the original snapshots and
  controls; the full matrix executes 80 configurations.
- **Interaction:** `interaction.{y,crg}` adds nonprimitive typed user values,
  common/parse/lex params, all five recovery hooks, `on_error_reduce` with LAC,
  token deletion recovery, predicate failure and extra-input rejection; eight
  configurations run across both formats, LALR/PSLR and both backends.
- **Repair:** `repair.{y,crg}` verifies typed `%error-token` insertion for a
  missing token with LAC off/on and PSLR; twelve configurations run across both
  formats and both backends.
- **Controls:** the seven existing iCalendar specs pass unchanged
  (`crystal spec spec/ical_example_spec.cr`), and C1's token-profile matrix remains
  part of `make spec-crg`.

## Gates

- `make spec-correctness-c2` and `make spec-correctness-c2-full`: pass.
- `make lint`: 259 files, 0 failures.
- `make test`: 1,731 examples, 0 failures.
- `make spec-crg`: token-profile control, full 100-configuration error-reduction
  matrix, pure-LAC control, `.crg` frontend execution and PSLR fixtures pass.
- `make spec-logos`: 1,731 Logos specs and generated-lexer contracts pass.
- `bash spec/integration/crystal_generator_features.sh`,
  `bash spec/integration/parameterized_contracts.sh` and
  `make spec-cli-lifecycle`: pass.
- `crystal spec spec/ical_example_spec.cr`: seven examples pass.
- Isolated branch inventory: 1,982 rows audit with the known 17 source-provider
  warnings, source pins and export equality intact. The pre-existing shared
  `plans/project` store still references absent preserved/stashed main Command-IO
  files and is preserved unchanged; follow [gate instructions](../../handoff/generator/GATES.md)
  for the isolated clone check.

## Independent review

[Review of `ae86f95`](../c2-independent-review/README.md) reruns the gates, verifies
the unchanged seed snapshots and adds four maintained LAC boundary
characterizations. No blocking C2 runtime regression was found; C3 remains next
in the canonical parity plan.
