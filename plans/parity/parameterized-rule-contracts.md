# Parameterized rule declaration contracts (complete)

Completed 2026-12-20 against `ruby/lrama v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`). Reference/dependency pins and
symbol selection remain unchanged; this phase does not reopen the deferred lookup
re-audit or the completed reference scanner/action isolation algorithms.

## Red → Green

```bash
CRYSTAL_CACHE_DIR="$PWD/.crystal-cache" crystal spec spec/parameterized_rule_contracts_spec.cr
```

The first regression failed with `no parameter named 'is_inline'`. After adding
the source keyword, the first four specs passed. A source-backed Unicode inline
lowering regression then failed: expected ` /* é中 */ $$ = f( 42 , $2); ` but got
` /* é中 */ $$ = 42 ($1, $2); `. Character reference offsets had been used as byte
slices. Matching the source's character slicing fixes this without changing
reference scanning, binding or substitution order. All five focused specs pass.
[Archived logs](../receipts/parameterized-contracts/README.md) preserve both Reds
and final Green.

## Integrated behavior

Rule construction accepts `is_inline: true/false`, with the source false default.
The existing native `inline:` keyword and positional fifth Boolean remain;
explicit source `is_inline:` wins if both keyword names are supplied, including
false. Evaluation uses `is_inline:` so real parsed declarations exercise it.
Native-only compatibility combinations have explicit unit assertions.

Parameters, RHS arrays and tag objects retain identity. Required arity is captured
at construction even if the parameter array later changes; display uses the
current parameter contents through Crystal's IO protocol. RHS default fields and
replacement/clear behavior retain their assigned objects. Ordinary and inline
records keep parsed parameter/tag/symbol/action identity through preparation.

Inline action replacement now slices the entire code and individual references
by characters, preserving multibyte comments/text around substituted and shifted
references. Reverse substitution and prior quote/comment/cache isolation behavior
remain in place; no registry lookup or selection algorithm was changed.

## Paired and generated acceptance

`make spec-parameterized-contracts` compares 24 complete scoped observations per
frontend against [the pinned oracle](../../spec/fixtures/parameterized_contracts/oracle.jsonl),
using independent [Ruby](../../scripts/audit/parameterized_contracts.rb) and
[Crystal](../../scripts/audit/parameterized_contracts.cr) collectors. Twelve direct
constructor cases cover arity 0/1/2, both flags and tagged/untagged records, before
and after shared-array mutation. Three observations capture RHS defaults,
replacement/identity and clearing. Nine parsed cases retain full field, token,
span, action and identity snapshots before/after preparation and complete lowered
raw IDs/locations/line/tag/code/reference/precedence data or exact failure messages.
They cover ordinary, zero/one-parameter inline, nesting, tags, precedence, arity
and unknown-call failures, plus Unicode inline substitution.

Reference payloads include explicit tag text and columns; broader synthetic-tag
location and native token domains retain their previous bounds. No filtering or
message/span normalization is applied. Source/native exception classes remain
language-specific. These integration cases preserve existing parameter selection
outcomes; they do not claim an exhaustive resolver validation re-audit.

The same gate builds four frontend/generated-lexer combinations. Each executes
ordinary wrapping (4 + 10) and Unicode inline expression substitution (10 + 4).
Complete stdout agrees with two compiled source C parsers: eight native parses,
two source parses. Native hash-comment/interpolation/cast syntax and source C
syntax use explicit paired language fixtures, not whole-program text equality.

[The workflow](../parameterized-workflow.json) fingerprints source library/templates,
native/dependency code, fixtures, specs, collectors and configuration. Its
[verification/completion archive](../receipts/parameterized-contracts/README.md)
records 24 executed direct observations each. Generated execution is separate,
excluded from receipt counts. Only the typed Boolean Rule#inline? query receives
a new exact completion claim. Other constructor/type/helper scopes remain partial;
existing imported RHS/display statuses retain their historical scope and do not
become whole-class or whole-method receipts from these new observations.

Shared gates pass: lint 198 files; default and Logos suites 1,382 examples each;
Logos generated lexer, build, Alys, inventory and real reconciliation/worklist.
All 196 unchanged source Parser/Grammar examples pass. Existing lowering/action,
quote/comment and declaration oracles pass; runtime execution passes 192 native
parses across eight programs with six complete source C trace comparisons.
The first parallel quote/comment run lost `crystal-run-main.tmp`; its CLI scratch
file collided with another gate. It was rerun successfully with a dedicated cache:

```bash
CRYSTAL_CACHE_DIR="$PWD/.crystal-cache/parameterized-contracts-consumers" make spec-quoting spec-declarations
```

The source check used isolated Git config and mise Ruby with `RUBYLIB=lib:spec`:
`rspec spec/lrama/parser_spec.rb spec/lrama/grammar_spec.rb` from `lrama/`.

That tool orchestration failure is not contract Red evidence. Eleven ledger rows
were reviewed: one new query completion, six partial rows and four preserved
historical imported ported statuses. No historical RHS/display claim was broadened.

## Native bounds and handoff

Native fields require typed String, token/RHS arrays, Tag/nil and Bool values;
counts/locations use Int32. Source's dynamic object/encoding/integer domains and
mutable String conventions remain outside the scoped claim. Source Parameterized
is a class and native Parameterized a module. Constructor alias priority is a
native extension. Neither whole constructor/class nor complete C-template/native
runtime equivalence is asserted. [Migration](../../docs/migration.md#parameterized-rule-construction).

Root registry ownership was not changed: native Grammar still has a separate
parameterized-rules view. [Programmatic registry edits](parameterized-registry-projections.md)
is the next coherent phase, starting with Red for replacement-array identity and
continuing through injection/prepending, lowering and generated execution while
preserving existing selection/cache lifecycle boundaries.
