# Directive token boundaries — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Resume AGENTS.md gates before beginning the next atomic feature.

## Source-backed intake

Current source PERCENT_TOKEN_PATTERN rejects a directive prefix followed by
`[-a-zA-Z0-9_.]`. Its lexer spec explicitly rejects `%tokens`, `%token_extra`,
`%token.A`, `%token-extra`, `%expect0` and `%after-shift-error-tokens`.
Native percent_pattern currently joins escaped directive names without that
boundary; the optional Logos path also needs independent characterization.
This is source/implementation inspection, not completed runtime evidence.

## Ordered work

1. Read both frontend directive paths and nearest vendored lexer/parser tests.
   Build paired failing cases for all source suffix classes, prefix-overlapping
   directives, valid separators and EOF, plus native `%lexer` extensions.
2. Preserve complete errors, spans and following tokens. Reject invalid long
   names as source does; do not silently accept a known prefix and trailing ID.
   Verify both grammar frontends and generated programs.
3. Run all required gates and scoped oracles, update per-symbol evidence and
   the main plan, commit and sync before starting another feature.
4. Continue Rule/default/collection and resolver audits, then bitmap/Digraph and
   LALR/IELR state work in the upgrade plan. Keep source/vendor pins unchanged.
