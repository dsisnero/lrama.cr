# Quoted aliases and tag paths — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Resume the gates in AGENTS.md before starting this separate atomic feature.

## First feature

Read current Lexer#lex_token/TAG_PATTERN, nearest lexer/parser alias/tag specs,
native scan_string/scan_tag and LogosToken patterns. Character escape/code
behavior already has a paired oracle and must remain intact.

1. Characterize token kind, raw payload, span and failure phase for quoted
   aliases with escaped quotes/backslashes, empty strings, embedded/escaped
   newlines and malformed/unclosed strings. The default native scan_string still
   uses a lazy dot pattern; Ruby handles escapes explicitly. Logos has its own
   pattern, so compare both backends with the exact pinned source before fixing.
2. Characterize simple and member-path tags: first-character rules, dot/arrow
   segments, malformed paths and invalid whitespace/digits. Ruby TAG_PATTERN
   supports member paths; both native patterns currently use <\\w+>.
   Preserve raw token text and Tag#member behavior rather than decoding aliases
   or inventing type semantics at lexing time.
3. Port failing source specs early, including the escaped-string-alias parser
   example. Fix existing scanners/patterns, not a parallel lexer. Exercise alias
   lookup through parse/prepare and rule binding; use exact diagnostics/spans in
   the supported column domain and keep wider Unicode-column gaps explicit.
4. Run native lint/test/inventory/build, scoped paired oracles, generated params,
   Logos/generated lexers and Alys plus relevant source specs. Refresh the
   inventory and plan, commit and sync before another feature.

## Following work

Remaining parser diagnostics and Rule/default/collection contracts, then state
analysis (Digraph/bitmap iteration/LALR/IELR), CLI/reporting and broader codegen
in upstream-upgrade.md. Keep native collection and output-target decisions
explicit; reference/dependency updates are not resume prerequisites.
