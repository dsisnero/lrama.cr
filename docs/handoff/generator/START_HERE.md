# Generator handoff — supporting phase packets

Start with [the canonical status and queue](../../../plans/parity.md#where-we-are),
as required by `AGENTS.md` and `docs/resuming.md`. This packet supports that plan.

**Goal:** finish correctness before Crystal convenience features. Work on
`feat/crystal-idiomatic-generator`; C1-C3 are complete ([C3 receipts](../../receipts/error-witness-correctness/README.md)). C4 is next; C4-C6 remain open. Preserve the stash and vendor pins.

## First five minutes

```sh
git status --short --branch
git log -3 --oneline
mkdir -p temp/generator-handoff
export TMPDIR="$PWD/temp/generator-handoff"
export CRYSTAL_CACHE_DIR="$PWD/.crystal-cache"
make spec-correctness-c4
```

After the baseline gates required by `AGENTS.md`, this target exposes the
remaining C4 regex-preservation contract. Read only [C4's packet](C4.md), its failing
diff and the named source functions. Do not load all history, PDFs or every packet into a small context. The opt-in runner needs no
old ignored `temp/` files or network access.

| Order | Work packet | First Red command | Meaning of a Green seed |
| --- | --- | --- | --- |
| 1 | [C2 LAC/recovery](C2.md) | `make spec-correctness-c2` | Complete; promoted to normal `spec-crg` |
| 2 | [C3 error witnesses](C3.md) | `make spec-correctness-c3` | Complete; 25 maintained specs and full generated replay in normal gates |
| 3 | [C4 regex actions](C4.md) | `make spec-correctness-c4` | Literal-preservation seeds only; compile and execute expanded cases |
| 4 | [C5 core PSLR](C5.md) | `make spec-correctness-c5` | Nullable-pattern intake only; not 61-requirement conformance |
| 5 | [C6 qualification](C6.md) | Follow its matrix | Evidence for the stated supported domain, not all imaginable grammars |

`make spec-correctness-open` runs C2-C5 sequentially and returns nonzero if any
open phase fails. No `pending`, `skip`, xfail or allow-failure switch converts a
failure into a pass. Build/setup errors are not behavioral Red. Inspect the failure
reason.

## Why normal gates are still green

C2/C3 are maintained normal gates. The remaining C4/C5 opt-in contracts are
explicit `.cr` files under `spec/deferred/`;
normal `crystal spec` discovers `*_spec.cr`. **Passing only the directory to
`crystal spec` can discover zero tests. Use the exact Make targets.** The runner
verifies minimum example counts for C3-C5. Normal-gate Green does not clear these
acceptance blockers. After a phase is fixed, promote its contracts to the maintained
default/integration suite before closing it. Keep the assertions; do not leave
repaired tests opt-in.

## Nonnegotiable workflow

1. Confirm the phase's real Red; archive command, observed result and reason.
2. Implement the shared behavior. Never snapshot broken output as the new golden.
3. Run focused Green, expanded phase coverage and sequential normal gates:
   `make lint`, `make test`, `make spec-crg`, `make spec-logos`, plus phase checks.
4. Update phase evidence, accurate parity boundaries and the ordered **Next up**
   in `plans/parity.md`.
   Do not close the phase at its first Green seed.
5. Review and commit tests/implementation/evidence/plan together; pull/rebase,
   push and verify clean synchronization before starting the next phase.

Run Crystal builds sequentially; a shared `.crystal-cache` can race. Do not update
shards or vendor submodules merely to resume. Use [gate/inventory instructions](GATES.md).

## Authority and pins

- Ordinary vendor/parity baseline: `main` at `c4155c4`; Ruby lrama
  `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
- PSLR comparison/oracle: `ydah/lrama` at
  `5155ce7aecf3b7e16d91e79e7e4f81cb8382439c`.
- Paper definitions govern the semantic target; vendor and Bison implementations
  are pinned comparators. Current vendor passes 58 requirements and excludes
  ERR-05/06/07. Our core-paper target must not inherit those LAC exclusions.
- All 61 native requirement results remain unverified in
  [the C5 checklist](C5-requirements.csv). The nullable probe is a known failure;
  a probe is not the complete external-oracle requirement check.
- [Source/paper evidence](../../pslr-verification.md) records sections and pins.
  Local PDFs are under `docs/papers/`. A Bison PSLR fork/version is not pinned;
  do not claim it was tested or use an unspecified implementation as the oracle.

The large [branch history](../../crystal-generator.md) and
[master correctness plan](../../generator-correctness.md) are background. Read
supporting history only when the active packet cannot answer a concrete question.
