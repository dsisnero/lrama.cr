# Resuming work

## 1. Read where we are

Start with [the parity plan](../plans/parity.md) → **Where we are** for focus,
ordered next features, area status, and known gate failures. Follow the first
**Next up** link to its feature-phase scope and shared acceptance criteria.
Use the branch queue in that same plan. The [branch policy](branch-policy.md)
separates vendor tracking, the accepted generator core and its ergonomics child.
`feat/crystal-idiomatic-generator` is preserved integration history; ongoing work
uses `feat/crystal-generator-core` or `feat/crystal-generator-ergonomics`. Follow the active area to its
small-context packet; the handoff is supporting detail, not a second current queue.
Component fixes are internal tasks: continue across them until the whole active
phase delivers its capability and passes its integrated checks. The phase plan
is current; the [original roadmap](../plan.md) supplies historical detail. Keep the live plan within 200 lines /
16,000 UTF-8 bytes and load only the active feature page; `make inventory` checks
this size budget before discovery.

Use [the committed export](../plans/inventory/ruby_baseline.json) for individual
parity decisions. Its initial `missing` rows are unaudited discovery results.
Validate it before relying on it:

```bash
make inventory
```

The ignored SQLite store is canonical; the export seeds a missing store. Imported
claims remain historical until reverified. [Toolchain and evidence commands](porting.md)
explain the required environment and exact receipt policy.

## 2. Confirm the working tree

```bash
git log --oneline -10
git status
```

Identify existing local changes and preserve them. Do not mix unrelated work
into a feature commit.

## 3. Check the baseline

Configure `PORTING_BIN` and `PORTING_GRAMMAR_DIR` from [the tested workflow](porting.md),
then run:

```bash
make inventory-preflight
make lint
make test
make inventory
```

The gate validates binary/grammar hashes, full source occurrences, clean vendor
files, baseline/identity drift, references and store/export equality. It never
resets an existing store or regenerates historical TSVs. Resolve new failures
before proceeding; preserve recorded Ruby discovery/runtime boundaries.

## 4. Pick the next feature

Follow the active phase in **Next up** and its exit criteria. A message-prefix
fix or helper audit does not end a phase; record the result and continue the next
internal task. Preserve completed evidence instead of rerunning unrelated audits.
Read the pinned `lrama/` implementation and
nearest upstream specs, add characterization tests, then implement the behavior.
Use the [entrypoint's definition of done](../AGENTS.md#definition-of-done) and
commit guidance. Update inventory evidence and refresh the plan before committing.
Use the [required feature loop](../AGENTS.md#required-feature-loop): first add
and run the intended failing test, then implement and prove Green, run code gates,
update parity and actionable next steps, and commit/sync the complete phase.
Record the Red command and its contract failure, plus Green/integration results,
in the phase evidence. The next queued phase must name its first task, intended
regression, source evidence and observable acceptance checks before ending.
Documentation-only work uses document validation and applicable gates.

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
`uniwidth` dependency. Details are in [Development](development.md). The historical
`make inventory-legacy` target needs the installed cross-language skill override
on this host. It is migration-provenance validation, not the live gate.

The Alys patch is pushed to its fork; `temp/alys` and profiling traces are
disposable. Source records live in [the patch note](patches/alys-macos.md).
The sibling `../shards_issues/regex-automata.1.md` issue note and the separately
edited `/Users/dominic/.agents/skills/crystal_forge` checkout are outside this
repository; inspect their state separately if returning to profiling/skill work.

Use the locked local Ameba through `make lint`. Keep the reviewed SQLite identity policy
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
