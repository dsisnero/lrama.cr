# Declaration code records and consumers (complete)

Completed 2026-12-20 against `ruby/lrama v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Reference and dependency pins
remain unchanged. This phase preserves existing resolver selection and action
reference isolation; it does not reopen the deferred lookup/validation re-audit.

## Red → Green evidence

`crystal spec spec/declaration_code_contracts_spec.cr` first failed at the intended
`undefined method 'ident_or_tags=' for Lrama::Grammar::Printer` regression.
After implementing Printer setters, the same focused suite exposed the canonical
record gap: `undefined method 'token_code' for Lrama::Grammar::CodeDeclaration`.
A separate source-backed array-replacement regression then failed at
`undefined method 'printers=' for Lrama::Grammar`.

With the required writable native cache configured, run:

```bash
CRYSTAL_CACHE_DIR="$PWD/.crystal-cache" crystal spec spec/declaration_code_contracts_spec.cr
```

All five focused specs pass. The [archived Red/Green outputs](../receipts/declaration-code/README.md)
retain those contract failures and the final passing result. A cache-permission
setup failure during the first Green attempt was corrected; it is not Red evidence.

## Integrated behavior

- Printer's three typed fields are writable, retain assigned object identity and
  return the assignment value. Destructor and ErrorToken retain read-only fields.
- Grammar arrays now retain Printer, Destructor and ErrorToken objects directly;
  evaluation creates them through source-compatible `add_printer`, `add_destructor`
  and `add_error_token`. Each helper returns its actual canonical array.
- Source public `printers` and `error_tokens` arrays can be replaced with typed
  arrays. Selectors, code tokens, location spans and declaration line numbers are
  retained. Prepare passes those same records into existing binding routines;
  copying conversion builders are removed. Mutating an already bound Printer's
  code remains visible through its symbol, matching source object identity.
- Native `targets` and `code` compatibility readers on all three records forward
  to `ident_or_tags` and `token_code`. The standalone native CodeDeclaration
  constructor remains, but root arrays now require their corresponding record.
- PrinterCode/DestructorCode delegation and diagnostics are characterized with
  plain/typed/value/location/index/named references, protected strings/comments,
  malformed endings, repeated references and Unicode offsets. C translation is a
  public utility; native code generation uses its established Crystal translation.

## Acceptance and receipt scope

`make spec-declaration-code` compares 74 complete scoped observations from
[independent Ruby](../../scripts/audit/declaration_code.rb) and
[Crystal](../../scripts/audit/declaration_code.cr) collectors, in both frontends,
against the pinned [oracle](../../spec/fixtures/declaration_code/oracle.jsonl).
They retain full selector/code token text/class/span, line numbers, cache identity,
setter/helper returns, canonical node/record/symbol identity, ordered root arrays,
prepare snapshots, translated text and exact failure messages. Binding snapshots
preserve existing selection outcomes; they are not a new resolver priority audit.
The source has no public destructor-array reader: its storage is inspected only
by the oracle collector; the native getter remains an extension.

The same gate compiles eight LALR/IELR × frontend × generated-lexer programs. Each
executes two record variants: parsed repair value 11 and replacement repair value
23. Forty-eight parses and sixteen direct repair probes assert full expected
output: normal value 4 and missing-NUM insertion before `;`. Full acceptance later
confirmed by direct source C execution that empty input also inserts the missing
NUM/SEMI pair and yields `value=11/23`, status 0 (with syntax diagnostic retained);
`spec/fixtures/declaration_code/native.expected` was corrected accordingly.
The [generated helper](../../scripts/audit/declaration_code_execution.cr) checks
real compiler/runtime behavior; it does not compare native repair to source C.

[The workflow](../declarations-workflow.json) fingerprints source/native/dependency
files, collectors, specs, integration, fixture and configuration inputs. Its real
[verification and assessment](../receipts/declaration-code/README.md) certify the
74 direct observations each. Generated execution is a separate gate and is not
included in receipt counts. Twenty-one API/class rows were reviewed; seventeen
previously missing rows become partial. No whole-class completion is requested.

Shared gates pass: lint 196 files; default and Logos suites 1,372 examples each;
Logos generated lexer, build, Alys, SQLite inventory and real reconciliation/worklist.
All 42 unchanged upstream Code examples pass. Declaration, root-projection, action
and quote/comment oracles pass; the full runtime gate passes 192 parses across
eight programs with six source-generated C trace comparisons. The initial policy
assessment rejected missing grouped implementation links; those references were
added through Porting and fresh verification/assessment is eligible.

## Native bounds and migration

Native records require typed, non-nil selector arrays, UserCode and Int32 line
numbers. Source Printer additionally supports omitted/nil Struct fields, reflective
access, Struct value equality/hash and other Ruby object APIs. These remain
outside the typed contract; native Printer keeps its existing object identity
conventions. Required locations/String/integer domains and synthetic reference-tag
location differences retain the earlier token/reference boundaries. Reference
payload comparisons include tag text; no full synthetic-tag metadata claim is made.
Native exception classes represent the exact scoped source messages.

Printer/destructor declarations retain the established native runtime boundary:
Crystal output does not add Ruby/C printer/destructor callback machinery. ErrorToken
feeds the native repair-token emitter and is executed above. Source/C translation
utilities and native reference syntax are distinct supported domains, as before.
Array replacement affects preparation/binding; changing a selector after prepare
does not promise automatic rebinding. No binding selection algorithm was changed.
See [migration recipes](../../docs/migration.md#declaration-code-records).

Next: [auxiliary code projections](auxiliary-code-projections.md), starting with a
failing test for post-parse `grammar.aux` edits being ignored by generated output.
