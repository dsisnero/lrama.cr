# Crystal grammar design review and generator survey

Reviewed 2026-12-28 on `feat/crystal-generator-ergonomics`, source checkpoint
`d004d48`. This revisits [the original design](../crystal-grammar.md) and its
borrowed-generator roadmap. These are recommendations, not implemented features
or new parity claims. [Branch boundaries](../branch-policy.md) still apply.

The follow-up [blog/vendor readiness assessment](vendor-update-readiness-2026-12-28.md)
checks ydah's current posts and exact release/master references separately from
our unchanged source pin. Vendor migration remains its own qualification phase.

## Assessment

Keep the architecture and most of the surface language. Typed named captures,
Crystal action expressions, explicit rule result types, EBNF/combinators and
lowering into the existing LR engine are sound choices. Preserve `.y`, ordinary
LALR/IELR lexing and the explicit PSLR/backend boundaries.

Change the priority order and tighten the semantic contracts. The main gaps are
explainability, predictable semantic values and errors, source/trivia ownership,
and a clear distinction between grammar syntax and optional AST infrastructure.
Keep the existing action fences and their host-language-aware scanning; punctuation
alone cannot prevent delimiter collisions in strings, heredocs or comments.
Adding every attractive generator feature would make the language harder to
learn and maintain. Do not redesign working punctuation merely for resemblance
to Crystal; compatibility and understandable behavior matter more.

## Primary-source comparison

Documentation was read for design comparison; no competing generator was installed
or benchmarked. Moving `master`/`trunk`/`stable` documentation is evidence of the
retrieved description, not a pinned executable conformance result. Bison's direct
manual fetch failed; its indexed official manual excerpts supplied the cited
sections. Lezer's direct page fetch failed; its indexed official guide supplied
that comparison. No performance ranking follows from this survey.

| Generator | Relevant documented design | Recommendation for our grammar |
| --- | --- | --- |
| Menhir | Parameterized rules, inlining, incremental checkpoints and maintained diagnostic-message files. [Manual, version 20260209, §§5, 9, 11](https://gallium.inria.fr/~fpottier/menhir/manual.html) | Keep combinators. Borrow diagnostic-corpus maintenance and inspection ideas; distinguish token-fed checkpoints from edit-based incremental parsing. Our bounded witness search must retain explicit incomplete results. |
| LALRPOP | Typed macros and `=>?` actions returning a result with a parser/user error; recovery is a separate facility. [Macros](https://lalrpop.github.io/lalrpop/tutorial/006_macros.html), [fallible actions](https://lalrpop.github.io/lalrpop/tutorial/007_fallible_actions.html), [recovery](https://lalrpop.github.io/lalrpop/tutorial/008_error_recovery.html) | Adopt an explicit typed failure channel for actions and converters. Do not infer automatic recovery or transactional rollback from the arrow. Include trailing-separator combinators. |
| ANTLR 4 | Alternative labels generate specialized parse-tree contexts/events; lexer commands include modes, mode stacks and channels. [Parser rules](https://github.com/antlr/antlr4/blob/master/doc/parser-rules.md), [lexer rules](https://github.com/antlr/antlr4/blob/master/doc/lexer-rules.md) | Separate alternative metadata, CST traversal and semantic AST generation. Use annotation-style labels because `#` is already a comment. Borrow mode-stack/trivia concepts only with defined lexer lifetime and recovery behavior. |
| Ragel | Finite-state composition, scanner actions, visualization and streaming buffer responsibilities. [Ragel 7.0 guide, §§2.7, 5, 6](https://www.colm.net/files/colm-suite/2026.08/ragel-guide.html) | Keep the structured lexer IR and add inspectable lexical decisions. Do not expose transition operators throughout parser rules. Streaming needs retained token prefixes and explicit input ownership. |
| Bison | Counterexamples, explicit empty rules, push interfaces and cleanup on discarded symbols. [Official manual, §§3.3.2, 3.7.7, 4.2, 8.1](https://www.gnu.org/software/bison/manual/bison.pdf) | Improve conflict explanations and opt-in empty-rule linting. A conflict count is weaker than identifying the conflicts. GC does not justify copying C destructor semantics unchanged, or eliminate cleanup requirements for external resources. |
| Lemon | Named semantic aliases, a token-fed parser and keyword fallback after a token would cause an error. [Manual, §§3.2, 4.2, 4.4.7](https://sqlite.org/src/doc/trunk/doc/lemon.html) | Keep named captures; consider push input separately. Do not equate error-time keyword fallback with PSLR contextual scanning. Add capture-usage diagnostics as our own authoring feature. |
| Lark | EBNF/templates, tree aliases, namespaced imports and explicit overrides/extensions. [Grammar reference](https://lark-parser.readthedocs.io/en/stable/grammar.html) | Borrow a clear namespace/export contract before adding grammar composition. Avoid implicit override order. Its lexical priority rules are not our existing scanner contract. |
| Tree-sitter | Fields/aliases, extras, immediate tokens, reserved-word sets and dynamic conflict handling. [Grammar DSL](https://tree-sitter.github.io/tree-sitter/creating-parsers/2-the-grammar-dsl.html) | Borrow stable field names and adjacency/trivia concepts. Dynamic conflicts rely on capabilities beyond our deterministic LR modes; a declaration must not pretend to implement GLR. |
| Lezer | Contextual tokenization, specialization, scoped skipping, external tokens and reusable tree fragments. [System guide](https://lezer.codemirror.net/docs/guide/) | Useful models for contextual keywords, interpolation and indentation adapters. Scoped trivia and context-sensitive reuse need state contracts; they are not cheap grammar sugar. |
| pest | Ordered choice, silent/atomic rules, implicit whitespace and explicit end-of-input matching. [Grammar syntax](https://pest.rs/book/grammars/syntax.html) | Borrow the idea of explicit omission/adjacency and clear whole-input entry points. Do not borrow PEG choice/backtracking semantics for our LR alternatives. |
| Ruby Lrama | The pinned source has parameterized/inline rules and combinators. Current master also describes stack-pattern diagnostics, interpretation, expanded grammar output, automaton diffing and validated sentence generation. [Current NEWS](https://github.com/ruby/lrama/blob/master/NEWS.md), [local pinned NEWS](../../lrama/NEWS.md) | Prioritize inspecting the grammar the tool actually builds. Current-master tooling is a research lead, not a feature available at our pin or a reason to update vendors during ergonomics work. |

## Corrections to the existing document

These are local source observations, distinct from the borrowed ideas above.
The focused check and baseline are archived in
[the review receipt](../receipts/grammar-design-review/README.md).

1. **Recovery is not currently auto-enabled by an `error` production.**
   [Command rendering](../../src/lrama/command.cr) passes the CLI recovery option;
   the generator defaults it to false. Generating the maintained AST fixture
   without `-e` emits `ERROR_RECOVERY = false`, despite its error production.
   Automatic activation is a possible future policy, not the present contract.
2. **The built-in error symbol does not currently contain a diagnostic object.**
   [ParserCore](../../src/lrama/runtime/parser.cr) pushes nil when shifting the
   recovery error symbol. A typed repair token declared by `error_token` is a
   different mechanism. Structured recovery context would be a new capability.
3. **Implicit semantic projection needs clearer wording.**
   [Lowerer#lower_sequence/default_action](../../src/lrama/crg/lowerer.cr) collects
   nonliteral semantic values for default actions, including unbound symbols.
   Unbound does not mean universally discarded. With an explicit action, an
   unbound symbol does not introduce a named local. Literal omission is separate.
4. **General type-parameter syntax is already parsed.**
   [Parser#parse_rule](../../src/lrama/crg/parser.cr) accepts `<T>` parameters;
   the lowerer substitutes their bindings. The paragraph describing this as only
   future syntax is stale. This observation does not certify arbitrary Crystal
   type syntax or compiler-level generic inference.
5. **Quantifier helper caching is overstated.** The current
   `create_quantifier_helper` allocates a unique helper name per lowering call.
   Do not promise universal reuse by `(symbol, quantifier)`. Any sharing must
   preserve action timing, source locations and instantiation context.
6. **A zero-width lexer example is a poor default.** Replace the string-body
   example's `/[^"]*/` with `/[^"]+/`; empty strings can be represented by no
   body token between delimiters. Separately specify and test progress checks
   for nullable token patterns and repetition of nullable grammar elements.

The original document also mixes current syntax with reserved proposals such as
fallible arrows and labels, while the old roadmap still describes completed
correctness phases as blockers. Its open-decision list is historical. The
canonical plan and qualified supported-mode document govern current status.

## Changes I recommend

### 1. Specify action failure before introducing `=>?`

Cover token converters as well as reductions: numeric overflow often occurs
before a parser action can run. Define a generator-owned success/failure wrapper
rather than assuming Crystal supplies Rust's `Result`, or overloading nil/false
as failure. Do not use `ParseResult` for this: it represents a completed parse,
not an individual semantic action. Success must be able to contain nil, false,
or a value whose type itself is Diagnostic.

Start with fail-fast semantics for an explicitly returned domain failure:
record its diagnostic, return failed parse status, expose no accepted start value,
and leave the parser reusable. Ordinary programming/IO exceptions continue to
propagate. Existing `=>`, `parse`, and E1 contracts stay unchanged.

Do **not** silently catch every exception or immediately jump into syntax recovery
from an arbitrary reduction. Recoverable action failure needs a defined stack
checkpoint, token-consumption policy, hook order and replacement-value protocol.
Otherwise actions can run twice or mutate context before a rejected reduction.
Prefer mostly pure actions and explicit parse context; recovery is not rollback.
A separately scoped error-node result can report a diagnostic and retain a value.

### 2. Make authoring diagnostics more useful than generated-code comments

Preserve a source map through parameter expansion, EBNF helpers, action rewriting
and generation. A Crystal type error should identify the `.crg` action/capture,
expected type and instantiation chain, with generated location retained as detail.
Comments alone do not remap compiler errors. Prototype a compiler-version-tested
mapping/diagnostic adapter; do not invent a supported Crystal source directive.

Add useful lints: unused captures, likely accidental empty alternatives, unreachable
rules, nullable repetitions and token-pattern conflicts. Understand interpolations
and scopes when checking capture usage; a substring search is insufficient. Allow
intentional omission and narrowly scoped warning suppression, with a strict mode
that CI can enable. Keep failed/unknown analyses explicit.

Expose original and expanded grammar views with provenance, inferred types and
conflict reasons. Machine-readable output should have a versioned schema and stable
symbolic identities. Raw state numbers are not stable identities across edits.
A witness should explain its concrete tokenization, parser mode, LAC and fallback
configuration; replay it against the actual parser before advertising it. A search
budget exhaustion remains unknown/incomplete, not unreachable or globally minimal.

### 3. Stabilize semantic projection and the combinator library

Keep the existing default-value behavior compatible. Add an explicit discard
mechanism rather than making unbound nonterminals disappear. Adding a punctuation
alias or capture should not unexpectedly change a published rule's tuple shape;
require declared return types for public entry points and expose inferred helper
types in inspection output.

Specify separated versus terminated lists, optional trailing separators, empty and
nonempty variants, separator value omission, left-to-right action order and list
allocation/mutation. Reject or diagnose nullable repetitions with useful provenance.
Performance-sensitive helper sharing/inlining should be measured, not assumed.

Document that `X?` with an already nullable value type cannot distinguish absence
from presence carrying nil. Offer an explicit presence wrapper when needed; do
not break convenient `T?` defaults for everyone. The same principle applies to
synthetic repair values and missing CST nodes.

### 4. Give lexical behavior its own public contract

Specify the supported regex subset, byte/Unicode policy, flags, case folding,
keyword boundaries and ties. Crystal-looking `/.../` must not imply every Crystal
Regex feature. Keep hard keywords, soft/contextual keywords, ordinary lexer states
and PSLR lexical precedence distinct. Do not enable contextual filtering for
ordinary LALR/IELR as an ergonomics shortcut.

Consider named lexical precedence helpers that lower to the existing PSLR
relations, rather than asking beginners to memorize every operator. Retain the
precise operators for advanced users and reports. Parser precedence stays separate.

A push/pop mode stack and scoped trivia could help interpolation or nested strings,
but define EOF in each mode, reset on parser/lexer reuse, errors and recovery, and
unsupported backend rejection first. Indentation/dedent and external token adapters
need finite progress and span rules. They should not be a pile of side effects in
ordinary token converters. Preserve the current default/Logos capability matrix.

### 5. Separate lossless syntax from semantic ASTs

Extend existing CST support with an explicit contract for original token text,
comments/trivia, missing and unexpected tokens, and source ranges. A concatenated
`layout_text` value is useful but is not a complete lossless token/trivia model.
Clarify ownership of Bytes/source slices and source retention; span offsets should
have one documented base unit, with editor display/UTF-16 conversion at an adapter.

Alternative labels should first be stable metadata for diagnostics and optional
CST fields/traversal. Do not silently generate AST classes that replace declared
return types or compete with user actions. An opt-in schema/constructor layer can
come later if a consumer needs it. ASDL, red-green trees and visitors are separate
choices; adopting one does not require adopting all of them.

### 6. Add entry points and composition only with explicit boundaries

Named, typed entry points such as expressions/types are useful for REPLs and tools.
Specify whole-input versus prefix acceptance, EOF handling, remaining input,
parameter ownership and independent error state. A start declaration is not an
implicit permission to accept a prefix.

An opt-in generated parser/module name would improve library use without changing
filename-based legacy naming. Route it through the existing namespace and semantic
name collision policy; validate every emitted helper name too.

Grammar imports need namespaces, exports, cycle handling, deterministic expansion,
provenance and explicit extension/override rules. Keep lexical skip/keyword policy
from leaking unpredictably across module boundaries. Start with one concrete
consumer before building an extensible grammar module system.

Token-fed push parsing is distinct from incremental reparsing after edits. Both
need input/EOF contracts, but edit reuse additionally needs tree/context validity
and action-effect rules. Neither should be presented as a small API overload.

## Recommended order

| Order | Capability | First observable acceptance |
| --- | --- | --- |
| Now | Correct status/spec wording and keep this review as proposals | Documentation matches source and the local recovery-generation probe |
| E2, proposed next | Fail-fast typed action/converter failures | Generated success, nil/false, domain failure, exception propagation and reuse controls on both frontends/backends; error spans/status are exact |
| Next | Authoring diagnostics, provenance and expanded grammar inspection | A generated type error maps to its action/instantiation; deterministic inspection schema; a capture used only in interpolation is not falsely warned |
| Next | Explicit discard and precise list/presence contracts | Existing tuple/default shapes stay compatible; trailing-list and nullable-item cases have precise results or rejection |
| Consumer-led | Lossless CST/trivia, entry points and soft-keyword/mode adapters | Round-trip malformed source and retain spans/trivia; entry-point EOF/prefix and mode lifecycle controls pass |
| Later | Modules, visitors/schema tooling, push APIs | Dedicated consumer and separately scoped semantic contracts |
| Measure first | Compact tables, alternative code layout | Equivalent behavior plus compile-time, source-size, binary-size and runtime measurements |
| Separate architecture | GLR, edit-incremental reuse | An explicit architecture proposal; no silent change to LR alternative semantics |

Each behavior needs its own Red/Green packet and normal/generated acceptance.
New ergonomics stays on this child. Reproduced shared runtime correctness defects
belong on core first and merge forward. None of these recommendations updates the
vendor pin, certifies a Ruby parity row, or reopens completed C1-C6 reviews.
