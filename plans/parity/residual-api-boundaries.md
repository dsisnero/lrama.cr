# Residual API and inventory boundaries

This document records the final closeout review of every remaining `lib/lrama`,
`spec/`, and `doc/` occurrence in the canonical Porting ledger. It is the
classification companion to [full acceptance](full-acceptance-closeout.md).

## Native replacement boundaries

| Source surface | Native replacement and evidence | Status rationale |
| --- | --- | --- |
| `lib/lrama/context.rb` (C table/query context) | `TableBuilder`, `Generator::Crystal::Tables`, table/report/state phases (`spec/table_actions_spec.cr`, `scripts/audit/analysis_reports.*`, `scripts/audit/table_actions.*`) | Native exposes Crystal table vectors rather than Ruby's packed C action/debug/template context; the C-specific methods/constants are intentionally replaced. |
| `lib/lrama/output.rb` (C ERB template helpers) | `Generator::Crystal` and `generator/templates/parser.ecr`; aux/declaration/rule projection phases (`spec/auxiliary_code_spec.cr`, `spec/generator_params_spec.cr`, `spec/rule_code_projections_spec.cr`) | Source C template helper API is not ported; source-shaped aux/code data and Crystal output behavior are covered by existing phases, while remaining C template/ERB methods are explicit boundaries. |
| `lib/lrama/erb.rb` | Crystal ECR templates in `Generator::Crystal` (`src/lrama/generator/templates/parser.ecr`) | Ruby `ERB` helper is replaced by native ECR rendering. |
| `lib/lrama/parser.rb` Racc parser internals | `GrammarParser`, `Lexer`, `ParseError` and declaration/lexer/frontend phases (`spec/declaration_syntax_spec.cr`, `spec/grammar_parser_spec.cr`, `scripts/audit/declaration_syntax.*`, `scripts/audit/lexer_*`) | Racc-generated `_reduce_*`/`_racc_*` internals and Racc constants have no Crystal counterparts; `Parser#initialize`/`#parse`/`#on_error` historical partial rows retain their transition evidence and the replacement parser is exercised by native/full suites. |
| `lib/lrama/version.rb` | `src/lrama/version.cr` (`0.1.0` shard version versus source `0.8.0`) | Deliberate native package version; CLI version output is an existing documented boundary. |

## Partial public and internal domains

Remaining `lib/lrama` rows stay `partial` with a concrete native implementation
reference and the phase evidence that covers supported behavior:

- Grammar/rule/symbol/node/code/type registries and builders: implemented in
  `src/lrama/grammar/**`; residual source-only call shapes, typed/Int32 domains,
  nil/error-class differences and collection freezing are explicit partial bounds
  documented by the completed frontend/declaration/projection phases.
- State/states/actions/conflicts/annotations/counterexamples: implemented in
  `src/lrama/state/**`, `src/lrama/states.cr`, `src/lrama/counterexamples/**`;
  internal source helper names, graph/typed domains and frozen/writable APIs are
  scoped by the state/conflict/counterexample phase receipts.
- Lexer/location/token/option/command/reporter/tracer/diagram/digraph/warnings:
  implemented in matching `src/lrama/**` files; residual rows cover native
  nullable/checked domains, Hash adapters, optional Ruby gems, C/Crystal output,
  TTY/error formatting, and source internal helpers documented in the completed
  phase guides. Public sub-tracer, logger, reporter and command completions are
  recorded in the CLI/report receipts.
- Type/constant/container occurrences for these files map to their native class
  or module files where present; Ruby-only constants and source internal helper
  methods are partial boundaries rather than manufactured runtime claims.

## Upstream test and documentation occurrences

- **604 upstream RSpec test occurrences** are reviewed as `partial`: the full
  unchanged upstream suite passes 803 examples in isolated Git configuration
  (`GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null`), and each row links
  to the source test plus native characterization suites covering the behavior.
  Ruby source test identities remain discovery/reference occurrences, not Crystal
  test claims.
- **41 documentation example occurrences** under
  `lrama/doc/development/compressed_state_table/parser.rb` are `skipped`: they are
  a reference documentation parser, not part of the native library/CLI surface.
- **Namespace occurrences** are `partial` containers linked to their member
  implementation/phase evidence; they carry no independent behavioral claim.

## Final closeout rule

Every ledger row is therefore reviewed: no `missing` rows remain after this
phase. `partial` rows retain explicit boundaries and current evidence;
`intentional_divergence` rows name a deliberate native replacement or package
difference; `skipped` rows are reference/documentation-only. The resolver
lookup/validation re-audit remains deferred by the earlier user request and
retains its existing evidence rather than reopening completed state analysis
work.
