# Changelog

All notable user-facing changes to this project will be documented in this file.

Changes are grouped by release date and category. Only user-facing changes are included - internal refactors, test updates, and CI changes are omitted.

## Unreleased

### Reference baseline

- Vendored Ruby lrama now targets `6e5d75d` (`v0.8.0-193-g6e5d75d9`). The parity
  ledger is rebased with old evidence archived; changed constructor, identifier,
  and action-node contracts remain explicit planned work.

### Fixed

- Crystal parser names now remain valid for digit-leading output filenames and
  avoid the generated runtime/lexer namespace and simple declared semantic types,
  including emitted companion names. Ordinary names keep their existing form.


- Precedence declarations now support optional metadata and shared member writers;
  comparisons of one missing rank raise for ordering, matching upstream behavior.

- Precedence usage readers now start as `nil`; usage predicates and counts reflect
  direct mutations of the exposed conflict lists.

- Action references now retain parameterized renaming and named-symbol numbering;
  missing reference names report grammar errors.

- Grammar type declarations now compare by runtime class, id, and tag values
  rather than object identity.

- Bitmap array conversion now returns ascending positions, and constructors
  ignore negative positions to match upstream bit membership.

- Logos grammar lexing now shares its cursor with direct token reads and resumes
  correctly after Unicode user code and comments.
- Logos-generated lexers preserve grammar rule precedence for equal-length
  matches and reject unsupported lexer states during compilation.

### Changed

- Declared Crystal minimum now matches the dependencies (1.19.1).

- Updated Logos and its regex dependencies; generated lexers use standard shard
  resolution without custom search paths.
