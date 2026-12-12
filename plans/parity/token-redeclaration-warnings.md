# Token redeclaration warnings — complete

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Completed 2026-12-12. Previous: [generated actions](generated-reduction-actions.md).
Next completed feature: [mixed-reference warnings](mixed-reference-warnings.md).

## Behavior and implementation

`Warnings::TokenRedeclarations` walks existing ordered TokenDecl nodes and tokens,
keeping the first declaration and first alias for each original name. Repeated
names report current and first spans; repeated aliases distinguish reuse of the
first literal from assignment of another literal. A later alias never replaces
the first alias used for subsequent warnings. Precedence declarations are excluded.
History is local to each call, so a reused warning component starts afresh.

The dispatcher invokes this component before conflict warnings, independently
of the general warnings flag. Existing symbol preparation, aliases, token IDs,
parser generation and logger routing are preserved. No new declaration model or
resolver behavior is introduced.

A paired comparison caught the source location formatter's terminal newline,
which the shared native formatter omits. This warning component preserves that
newline locally, including the blank line between current/previous spans and the
logger's own final newline. Other parser/error formatter contracts are unchanged.
No source message text or whitespace is normalized away in the comparison.

## Evidence

- The eight initial upstream-derived dispatcher cases had six failures before
  implementation. All now pass, along with three native history/ownership cases
  and four native CLI flag/conflict combinations: 15 examples total. Assertions
  cover first-span/first-alias anchoring, full diagnostic newline structure,
  repeated invocation, block order, prepared symbol preservation and stderr routing.
- `make spec-token-warnings`: 17 complete observations match Ruby in default and
  Logos grammar frontends. Thirteen direct cases compare every raw logger call,
  rendered output byte, token declaration span/alias, prepared terminal metadata
  and invocation-reset/immutability result. They include same/different aliases,
  first alias introduced later, three declarations, duplicates within a block,
  interleaved names, a character token, comments/tabs and Unicode aliases.
- Four dispatcher snapshots compare general warnings off/on with/without an S/R
  conflict. Both source and native keep token diagnostics enabled and first;
  conflict warnings still respect the flag. CLI tests independently verify status
  zero, generated Parser output, empty stdout and the same stderr ordering.
- Unchanged source `warnings_spec.rb --example 'token redeclarations'` passes
  eight examples under installed mise Ruby/RSpec with isolated Git configuration
  and `RUBYLIB=lib:spec`. Use the environment in
  [materialization evidence](state-lookahead-materialization.md). The locked full
  source bundle remains unavailable; this is focused source evidence.

## Gates and scope

Final lint (181 files), default/Logos specs (1,098 each), regex inventory (1,294
declarations / 453 test rows), build, generated Logos integration and Alys pass.
The 69 terminal, ordered declaration, 42 conflict and 61 string/tag paired
observations remain green in both frontends; the string integration also executes
its generated parser. Source tests/checkouts, dependency pins and discovery
vocabulary are unchanged.

The component's class/constructor/warn rows are ported. Aggregate Warnings
constructor/dispatcher rows remain partial because mixed-reference and broader
warning changes still need their own evidence. The regex discovery ID
`warnings/token_redeclarations.rb::method::Warnings.warn` maps to the native
TokenRedeclarations instance method; its existing ID vocabulary is retained.
No full Warnings/CLI or malformed manually constructed declaration claim is made.
