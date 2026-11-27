# PR Workflow

## Commit Conventions

Follow the [canonical commit convention](../AGENTS.md#commits-and-session-completion):
`<type>(<scope>): <description>`.

Types: feat, fix, docs, refactor, test, chore, perf

### Examples

- `feat(grammar): support inline resolver for parameterized rules`
- `fix(state): avoid duplicate reduce actions in conflict resolution`
- `test(runtime): add parser location regression coverage`

## Branch Naming

Format: `<type>/<issue-number>-<short-kebab-description>`

### Examples

- `feat/312-crystal-codegen-table-compaction`
- `fix/287-runtime-location-offset`
- `docs/330-update-migration-guide`

## PR Checklist

- [ ] Code follows project guidelines (see [Coding Guidelines](coding-guidelines.md))
- [ ] Tests added/updated (see [Testing](testing.md))
- [ ] Documentation updated (if applicable)
- [ ] CHANGELOG.md updated for user-facing changes
- [ ] Lint/format checks pass
- [ ] All tests pass

## Review Process

1. Start from a scoped issue or the next feature in [the parity plan](../plans/parity.md).
2. Keep changes scoped to one behavior or subsystem.
3. Run Crystal quality gates locally before requesting review.
4. Address feedback with follow-up commits and keep docs/tests synchronized with code changes.
