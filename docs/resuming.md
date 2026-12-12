# Resuming work

## 1. Read where we are

Start with [the parity plan](../plans/parity.md) → **Where we are** for focus,
ordered next features, area status, and known gate failures. Follow the first
**Next up** link to its feature-phase scope and shared acceptance criteria.
Component fixes are internal tasks: continue across them until the whole active
phase delivers its capability and passes its integrated checks. The phase plan
is current; the [original roadmap](../plan.md) supplies historical detail. Keep the live plan within 200 lines /
16,000 UTF-8 bytes and load only the active feature page; `make inventory` checks
this size budget before discovery.

Use [the symbol ledger](../plans/inventory/ruby_port_inventory.tsv) for individual
parity decisions. Its initial `missing` rows are unaudited discovery results.
Validate it before relying on it:

```bash
make inventory
awk -F '\t' '!/^#/ && NF {print $3}' \
  plans/inventory/ruby_port_inventory.tsv | sort | uniq -c
```

## 2. Confirm the working tree

```bash
git log --oneline -10
git status
```

Identify existing local changes and preserve them. Do not mix unrelated work
into a feature commit.

## 3. Check the baseline

```bash
make inventory-preflight
make lint
make test
PORT_PARSER=regex make inventory
```

The Makefile invokes the canonical installed skill at
`${HOME}/.agents/skills/cross-language-crystal-parity`. Override
`PARITY_SKILL_DIR` if necessary; inspect the target before diagnosing discovery.
Require `PARITY_DISCOVERY_BACKEND=regex` and matching `backend` values in
`plans/inventory/*.metadata.json`. Keep regex vocabulary until a reviewed ID
migration. `make inventory` only checks; intentional manifest refresh commands
are in [Development](development.md).

Compare failures with the plan's recorded baseline. Resolve new regressions
before proceeding and do not claim a feature complete while gates fail.

## 4. Pick the next feature

Follow the active phase in **Next up** and its exit criteria. A message-prefix
fix or helper audit does not end a phase; record the result and continue the next
internal task. Preserve completed evidence instead of rerunning unrelated audits.
Read the pinned `lrama/` implementation and
nearest upstream specs, add characterization tests, then implement the behavior.
Use the [entrypoint's definition of done](../AGENTS.md#definition-of-done) and
commit guidance. Update inventory evidence and refresh the plan before committing.
Open only the active feature plan and the specific supporting evidence needed
for that task. Leave completed history and other area plans unread unless needed;
the main plan names the active area and what follows it. Planning conventions live
in [Session continuity](../AGENTS.md#session-continuity).

## Reset notes

Current progress and the active feature link live only in the parity plan; this
checklist does not duplicate its task status. Completed Reference fixes are
already committed. Historical audit tables can show old failures: rerun the
committed probes for current observations. Outputs and failing logs under `temp/`
are scratch data, not the current baseline. Completed feature pages are evidence,
not the current queue; follow the active feature link in the main plan.

Keep `shard.override.yml` with the lockfile: it selects the untagged regex-automata
allocation fix. Codespan is deliberately pinned around an upstream undeclared
`uniwidth` dependency. Details are in [Development](development.md). If inventory
fails with `Permission denied` before discovery, check installed helper modes
against the canonical skill scripts; this session restored executable bits on
23 byte-identical installed files. Do not mistake that installation fault for a
Ruby inventory drift failure.

The Alys patch is pushed to its fork; `temp/alys` and profiling traces are
disposable. Source records live in [the patch note](patches/alys-macos.md).
The sibling `../shards_issues/regex-automata.1.md` issue note and the separately
edited `/Users/dominic/.agents/skills/crystal_forge` checkout are outside this
repository; inspect their state separately if returning to profiling/skill work.

Use the locked local Ameba through `make lint`. Keep the regex inventory policy
and reference submodule pins unchanged during routine feature work. Native
reconciliation's zero-Ruby-facts result remains unusable as completion evidence;
see the main plan's separate parity-signoff limitations.

## Upstream Ruby test environment

Upstream tests use mise Ruby, while the default tool shell selects Homebrew Ruby
with a separate gem directory. As of 2026-12-10, the locked bundle lacks several
gem versions and `bundle exec` cannot start. Installed mise Ruby/RSpec can run
focused unchanged specs directly with `RUBYLIB=lib:spec`; the completed
[materialization evidence](../plans/parity/state-lookahead-materialization.md)
contains the exact command. Do not update dependencies merely to resume.

Use the installed mise Ruby explicitly when checking or running the locked suite:

```bash
cd lrama
PATH="$HOME/.local/share/mise/installs/ruby/latest/bin:$PATH" bundle check
GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 \
  PATH="$HOME/.local/share/mise/installs/ruby/latest/bin:$PATH" bundle exec rspec
```

Historical full-suite evidence at the current pin with mise Ruby 4.0.10:
803 examples, zero failures; this does not describe the current bundle environment.
The reference checkout
remains pinned; dependency lockfiles and coverage outputs are local artifacts.
The adversarial wrapper must inherit the same PATH to find this bundle. Its
zero-item completion report still does not establish behavioral parity.

The current reference's differential specs create Git repositories. Isolated Git
configuration prevents personal commit hooks or templates from changing the
fixture behavior. The first unisolated run hit a global minimum-message-length
hook; the isolated full suite passes without changing tests. After a future
vendor bump, rerun `bundle install` in `lrama/` when its Gemfile changes.

For transition evidence, use [the upgrade plan](../plans/parity/upstream-upgrade.md)
only when needed. The old ledger/probes are archived. Current contracts and
remaining native differences live in the parity plan and active feature guide;
historical optional-Precedence/token-action intake is not the current baseline.
