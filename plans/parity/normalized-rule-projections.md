# Programmatic normalized-rule projections (complete)

Source `Grammar`'s `rules` and `sym_to_rules` accessors now have native typed
setters preserving the exact supplied array/hash and shared rule/bucket identities.
The stores remain independent: replacement and mutation do not rebuild each
other. Explicit `fill_sym_to_rules` appends to retained buckets without clearing;
its return is now the current rules array, matching source.

## Red and Green

The focused `crystal spec spec/normalized_rules_spec.cr` run first failed with
undefined `rules=`. After that setter passed its two tests, adding index tests
failed with undefined `sym_to_rules=`. With both setters present, the explicit-fill
return assertion failed (nil versus the current rules array). The fix adds an
explicit return without changing the fill algorithm. All four contract tests
pass; two further native boundary tests characterize existing limits.
[Archived evidence](../receipts/normalized-rules/README.md) retains all three Reds.

## Integration and native bounds

`make spec-normalized-rules` compares sixteen complete observations per frontend:
ten rule/index replacement, clear, bucket mutation, number-based query and
repeated-fill observations, plus six complete LALR/IELR graph observations for
copied storage, index-only filtering and filtered normalized arrays. Payloads
retain ordered rule metadata and index buckets, raw IDs/locations, resolved
symbols, code/tag fields, nullability, precedence, lineage and query/helper
returns and identities. Graphs include every kernel/closure item, transition,
reduction/lookahead and default reduction. Replacing root stores after state
computation leaves the captured graph unchanged, matching source; this does not
promise regeneration from emptied stores or mutation of existing state objects.

Three source C programs and twelve native parses across both frontend/generated
lexer modes compare complete stdout: copied stores yield 5, index-only selection
yields 12, and a cloned normalized action followed by an explicit fresh index
fill yields 14. Rule IDs and the initial accept rule remain valid for generation.
Language-specific action syntax is explicit; complete generated C/Crystal text
is not equated. Execution is separate from direct verification counts.

Missing optional queries return nil; bang queries preserve exact error text for
a symbol with deterministic display. Default object displays include process
addresses and are not equated or normalized. Explicit source boundary probes
show Ruby honors a Hash default and raises on an unresolved LHS; native optional
lookup ignores Hash defaults and native fill skips unresolved LHS values. Two
native tests retain those existing boundaries. Nil/uninitialized symbol numbers,
Ruby dynamic collections/objects, arbitrary integers versus Int32 and custom Hash
behavior stay outside the shared ordinary numbered-index domain. Broader rule,
Grammar and query/fill rows remain partial; no new ported completion is claimed.

Changing nullable/FIRST sets, repeated prepare, automatic invalidation of already
built states and arbitrary normalized RHS edits are not established by this phase.

## Gates and next

Logos now tracks main at `42318eeb4a3c52da185ac5adbfb8a7ee1aa230cd`
(previously `705b2d2`), per the follow-up request. Targeted `shards update logos`
changed only that lockfile entry. Source/native/default/Logos checks and execution
are requalified on this dependency pin. The profile captures Logos and both regex
dependency source trees and records an additional sixteen-case compiled Logos
receipt check. No dependency sources or other pins are patched.

All gates pass on the new pin: lint 201 files; default/Logos 1,402 examples each;
focused audit lint two files; inventory 1,982 rows; build, Alys and generated lexer.
Rule-value/registry consumers pass 41/21 paired observations, plus registry execution;
runtime replay passes 192 native parses and six source C hook-trace oracles.
The unchanged upstream Parser/Grammar suite passes 196 examples. Inventory retains
the recorded 17 test-provider report warnings; declaration discovery and the
1,982-row SQLite/reference/export checks pass. The scoped
verification and eligibility check pass sixteen observations for each of source,
default native and Logos, retaining all six ledger rows as partial.
The host adapter resolves the profile's `TMPDIR: @cache` into the declared private
cache so Logos's C helpers can link inside verification. This is a tooling fix;
its initial linker failure is not feature Red evidence.
[Archived receipts and gate results](../receipts/normalized-rules/README.md).
Next: [rule-builder registry](rule-builder-registry.md), starting with the missing
replacement-array setter before pre-prepare builder edits, lowering and execution.
