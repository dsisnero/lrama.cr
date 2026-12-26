# C4 — Native Crystal lexical islands

Starting checkpoint: `6639bb7`, after completed C1-C3. Scope: the native `.crg`
literal/reference/capture pipeline and required existing generated-action
controls. Convenience work and C5/C6 remain outside this phase.

## Fresh baseline and Red

Preflight passes; lint passes 262 files; default specs pass 1,760 examples.
Root inventory reproduces the known nine references to absent preserved
Command-IO files; no store/stash reset or vendor change is performed.

[The fresh C4 Red](red.txt) executes three examples: one failure, one error and
the ordinary-regex helper control passes. With locations off, `/@x/` raises
`@x requires locations`; with them on, it becomes a regex containing
`location_stack[stack_base + 0]`. These seed assertions are preserved in the
normal suite, with the old path forwarding to it.

[Expanded Red](expanded-red.txt) executes nine examples with four failures and
three errors: later `$1` extraction corrupts regexes, percent strings are not
protected, regex/heredoc interpolation is mishandled and `end` in a converter
regex closes the block. [Compiled emission Red](emission-red.txt) is an actual
parser runtime failure, `converter literal bytes changed`: per-line embedding
adds spaces inside a multiline literal. [Converter-role Red](converter-roles-red.txt)
adds three capture errors at `:end`, `end:` keys and a continued `.end`
method, while the preceding 46 examples pass. These are behavioral failures;
compiler/setup diagnostics from intermediate edits are not treated as Red.

## Repair and proof scope

[The lexical contract](../../native-code-literals.md) defines supported forms,
interpolation, slash/division decisions, original character offsets, literal
bytes and explicit unsupported/ambiguous boundaries. The scanner is shared by
native capture, lowerer location rewriting, `UserCode` reference extraction and
normalization/emission. The latter preserves payload lines, CRLF, trailing spaces
and heredoc indentation. It does not assume every Ruby literal is Crystal.

Native lexical mode and known binding context survive inline and parameterized
copies. Real references still validate and translate; protected references do
not enter the binder. Source-compatible reference scanning remains the default,
with its existing C-shaped behavior. No broad source `.y`/Crystal parser claim
or whole-port completion claim is made.

## Maintained qualification

[Focused Green](green.txt): 49 examples pass, including the three original
assertions, all supported percent forms/delimiters, regex classes/escapes/options,
nested interpolation, real versus literal references, comments/chars, heredocs,
operator-method arguments, division, UTF-8 offsets, CRLF and converter keyword
roles. Unsupported/ambiguous forms produce diagnostics at source positions.

The [local compiler probe](local-syntax.txt) confirms the principal forms using
Crystal 1.22.3; the actual probe source is represented by the maintained generated
fixture, not an assumed Ruby grammar. A separate [local probe](keyword-syntax.txt) also confirms
`:end`, the `end:` key and continued `.end` syntax before adding them to the
compiled fixture.

The generated fixture checks 37 Boolean contracts per configuration, with one
negative control, across default/Logos CLI frontend configurations, default/Logos generated
lexers and locations off/on. It parses real input with typed `Array(Bool)`
results, inline and parameterized rules, regex converters, literal payloads and
real binding/span/positional locations. Converter guards check exact literal
values and keyword capture. Command literals are type-checked without execution.
This companion is attached to normal `spec-crg`, preserving its C1/C2/C3 gates.

## Gates, parity and next work

[Gate receipts](gates.json) and [summaries](gates.txt) record the required
normal/frontend/generated-runtime checks. [Generated execution](generated.txt)
passes eight configurations / 37 Boolean contracts each. The [input hashes](inputs.json)
identify the tested implementation and contracts. The documented isolated real
SQLite workflow [passes all 1,982 rows](inventory.txt), with the 17 known provider
warnings, without touching the shared store. This inventory receipt is appended
after testing the unchanged implementation commit; input hashes remain identical. Root
inventory retains its shared-store limitation. The native extension does not create a new reviewed Ruby parity
claim; there is no ledger status/export mutation. Counts remain 244 ported,
1,449 partial, 248 intentional divergences, 41 skipped: 1,982 rows and 17 known
source-provider warnings. The source pin remains
`ruby/lrama v0.8.0-193-g6e5d75d9 (6e5d75d9679195e0973e87b7d0736da0dfb6549c)`.

The canonical queue names C5 next, starting with `make spec-correctness-c5`
and nullable-pattern rejection, then qualification of all 61 native requirements.
Only that phase's packet should be loaded next. C4 closes after its complete
acceptance checks, evidence, commit and synchronization; passing seeds alone do
not close it.
