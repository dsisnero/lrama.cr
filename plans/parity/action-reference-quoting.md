# Action reference quoting and comments — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Resume the AGENTS.md gates before starting this separate atomic feature.

## Surfaced boundary

Source Lexer::Token::UserCode#_references skips quoted literals, line comments
(including escaped continuations), and block comments to their end or EOF.
Native build_references currently skips closed block comments but scans through
ordinary quoted text and line comments. Typed member tags are now characterized;
do not regress their pattern/capture numbering or reference cache.

Initial direct reproductions (reference numbers shown):

| UserCode text | Ruby | Current native |
| --- | --- | --- |
| `"literal $1"; $2` | `[2]` | `[1, 2]` |
| `// $1` then newline and `$2` | `[2]` | `[1, 2]` |
| `"#{ $1 }"` | `[]` | `[1]` |

The last row is a native Crystal target requirement: generator_params fixtures
use references inside Crystal string interpolation and execute successfully.
A blind port of C-string skipping would break that behavior. Do not label its
intentional extension as source parity or weaken existing runtime assertions.
Reproduction scripts/results from this intake live under temp/lexer-strings-tags;
rebuild a durable corpus before changes.

## First feature

1. Read current UserCode#_references/#skip_quoted_literal/#scan_reference, nearest
   source UserCode specs, native token/reference scanning, and generator action
   translation. Characterize plain quoted text, escaped quotes/backslashes,
   character literals, line/block comments and unterminated comments, with nearby
   real references and exact reference fields/spans/cache identity.
2. Add failing source-backed specs first. Separately characterize native Crystal
   interpolation: escaped interpolation markers, real interpolation expressions,
   nested quoted text/braces and typed references. Compile/run the existing
   generated-parameter fixtures as target evidence rather than forcing C output
   expectations onto Crystal interpolation.
3. Fix the single scanner, keeping source-compatible quote/comment exclusion
   where applicable and explicit native interpolation handling. Do not add a
   second reference cache or source/native parallel code model. Check action
   lexing boundaries separately if escaped quotes expose lexer-level problems;
   split that coherent follow-up rather than claiming all C lexing complete.
4. Run lint/test/inventory/build, all scoped oracles, generated params, both
   frontend/generated lexer paths and Alys plus focused upstream specs. Update
   inventory and the plan, commit and sync before the next feature.

Then finish remaining parser/Rule/default/collection audits and state analysis
(Digraph/bitmap iteration/LALR/IELR), CLI/reporting and broader codegen in the
upgrade plan. Preserve native collection/output-target decisions explicitly.
