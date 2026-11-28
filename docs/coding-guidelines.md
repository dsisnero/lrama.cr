# Coding Guidelines

## Code Style

- Format Crystal code with `crystal tool format src spec`.
- Lint with `make lint`; use `./bin/ameba --fix src spec` where safe.
- Keep code organized under existing namespaces (`Lrama::Grammar`, `Lrama::State`, `Lrama::Runtime`, `Lrama::Reporter`).

## Error Handling

- Use project error types (`src/lrama/parse_error.cr`) and warning modules (`src/lrama/warnings/**`) for parser diagnostics.
- Prefer explicit error paths over silent fallback for grammar parsing and state analysis.
- Keep CLI-facing failures actionable (include grammar location or option context when available).

## Naming Conventions

- Files use `snake_case.cr`.
- Specs end with `_spec.cr` and live under `spec/`.
- Modules/classes use Crystal constant style and project prefix `Lrama::...`.
- Grammar fixtures use `.y` files under `spec/fixtures/**`, `samples/`, or `examples/`.

## Documentation

- Document behavior changes in `README.md` and `docs/*.md` when user-facing behavior changes.
- Keep architecture/design notes in `docs/architecture.md` and migration-specific details in `docs/migration.md`.
- Add short comments only where parser/state logic is hard to infer from code alone.
