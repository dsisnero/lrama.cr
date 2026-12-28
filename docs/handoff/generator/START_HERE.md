# Generator handoff — supporting phase packets

Start with [the canonical status and queue](../../../plans/parity.md#where-we-are),
as required by `AGENTS.md` and `docs/resuming.md`. This packet supports that plan.

**Goal:** finish correctness before Crystal convenience features. Work on
`feat/crystal-generator-ergonomics`; C1-C6 are complete ([C6 receipts](../../receipts/product-qualification/README.md)). Follow the canonical next queue. Preserve the stash and vendor pins.

## First five minutes

```sh
git status --short --branch
git log -3 --oneline
mkdir -p temp/generator-handoff
export TMPDIR="$PWD/temp/generator-handoff"
export CRYSTAL_CACHE_DIR="$PWD/.crystal-cache"
make spec-product-smoke
```

After the baseline gates required by `AGENTS.md`, follow the canonical next
queued scope. C6's packet and the smoke target above are completed controls,
not a new acceptance blocker. Preserve the shared store/stash and use isolated
inventory. Do not preload all historical packets. User-authorized [E1 parse-result ergonomics](E1.md) is complete. Follow the
canonical queue for the next work. [Branch policy](../../branch-policy.md) keeps
shared correctness fixes in core and new conveniences on this child.

| Order | Work packet | Maintained command / first action | Meaning of a Green seed |
| --- | --- | --- | --- |
| 1 | [C2 LAC/recovery](C2.md) | `make spec-correctness-c2` | Complete; promoted to normal `spec-crg` |
| 2 | [C3 error witnesses](C3.md) | `make spec-correctness-c3` | Complete; 25 maintained specs and full generated replay in normal gates |
| 3 | [C4 regex actions](C4.md) | `make spec-correctness-c4` | Complete; 49 maintained specs and compiled execution in normal gates |
| 4 | [C5 core PSLR](C5.md) | `make spec-correctness-c5` | Complete core qualification; 52 normal contracts and all 61 catalog rows |
| 5 | [C6 qualification](C6.md) | `make spec-product-smoke` / `make spec-product-matrix` | Complete for its declared supported domain, not all imaginable grammars |

`make spec-correctness-open` runs C2-C5 sequentially and returns nonzero if any
maintained contract fails. No `pending`, `skip`, xfail or allow-failure switch converts a
failure into a pass. Build/setup errors are not behavioral Red. Inspect the failure
reason.

## Maintained regression gates

C2-C5 contracts are promoted into normal specs/integration targets. Historical
`.cr` paths under `spec/deferred/` forward to maintained specs. A directory-only
`crystal spec` invocation can discover zero tests; use the named Make targets.
Seed controls do not replace the full external C5 requirement check or C6's
supported-domain matrix. Preserve assertions and never convert failures to skips.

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

- Pinned C6 ordinary comparator: `c4155c4`. Main's Command repairs at `80aa05a`
  are synchronized into the feature. Ruby lrama remains pinned at
  `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
- PSLR comparison/oracle: `ydah/lrama` at
  `5155ce7aecf3b7e16d91e79e7e4f81cb8382439c`.
- Paper definitions govern the semantic target; vendor and Bison implementations
  are pinned comparators. Current vendor passes 58 requirements and excludes
  ERR-05/06/07. Our core-paper target must not inherit those LAC exclusions.
- All 61 native requirements pass with LAC in [the C5 checklist](C5-requirements.csv),
  linked to independent default/Logos reports and maintained runtime gates.
  These results qualify the core catalog and recorded seeds, not every extension.
- [Source/paper evidence](../../pslr-verification.md) records sections and pins.
  Local PDFs are under `docs/papers/`. A Bison PSLR fork/version is not pinned;
  do not claim it was tested or use an unspecified implementation as the oracle.

The large [branch history](../../crystal-generator.md) and
[master correctness plan](../../generator-correctness.md) are background. Read
supporting history only when the active packet cannot answer a concrete question.
