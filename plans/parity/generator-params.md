# Plural parameters in generated Crystal APIs — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Resume AGENTS.md gates before starting this separate atomic feature.

## First feature

Grammar already stores every %lex-param, %parse-param and common %param block in
ordered lex_params/parse_params arrays. Generator::Crystal still calls singular
last-param views, silently dropping earlier parameters. Read
src/lrama/generator/crystal.cr (parse_param_decl/lex_param_decl/build_param_decl),
generator/templates/parser.ecr, generator specs and generated lexer integration
before editing. Native parameter syntax is "name : Type"; C output is outside
this port's chosen target.

1. Add failing fixture-backed generation/compile/run tests for two parser params,
   two lexer params, mixed common/specific params, declaration ordering and the
   zero/one-param compatibility cases. Check generated getters, constructor
   arguments and actual values used by parser/lexer actions, not only strings.
2. Consume canonical plural arrays throughout generator helpers and the template.
   Emit all fields/arguments in source order while keeping existing debug and
   input conventions. Preserve one generator; do not add a parallel template.
3. Check invalid/empty parameter blocks, duplicate names within each generated
   class and collisions with constructor names such as input/debug. Decide and
   document clear native diagnostics without claiming C/Ruby type syntax parity.
   Common params belong to both classes; distinguish that from within-class
   duplicates. Retain singular Grammar views only as explicit compatibility APIs
   if callers still require them.
4. Use Ruby's parsed param arrays as the source-order oracle and native generated
   Crystal execution as the API oracle. Run default and Logos generated lexers,
   normal lint/test/inventory/build, all scoped contract targets and Alys.
   Update the plan/inventory, commit and sync before the next feature.

## Following work

Remaining parser diagnostics and Rule/default/array contracts, then state
analysis (Digraph/bitmap/LALR/IELR) and CLI/reporting in upstream-upgrade.md.
Precedence arrays deliberately retain the native mutable contract documented in
precedence-normalization.md; do not reopen that decision implicitly.
