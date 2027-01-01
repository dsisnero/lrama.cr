# Branch boundaries

The pinned Ruby vendor is the source reference. None of these Crystal branches
is a byte-for-byte vendor mirror; ordinary parity claims retain their documented
native boundaries and partial rows.

| Branch | Purpose | Allowed work |
| --- | --- | --- |
| `main` | Vendor-tracking Crystal port | Reviewed parity fixes and intentional native boundaries; vendor updates need explicit migration |
| `feat/crystal-generator-core` | Accepted native generator baseline | Correctness, compatibility, build fixes and necessary documentation within the C1-C6 supported domain |
| `feat/crystal-generator-ergonomics` | Child of the generator baseline | Additive Crystal APIs, authoring and CLI conveniences, with their own contracts |

The core starts at tested pre-E1 checkpoint `1372310`. It retains `.crg`, PSLR,
native Crystal output and all accepted C1-C6 behavior. These are deliberate
extensions/differences from the pinned vendor, so this branch is a maintained
native generator baseline, not a claim of complete vendor equivalence.

E1 `parse_result(lexer)` is a native API with no vendor counterpart. It belongs to
the ergonomics child. Existing accepted core APIs are retained; the boundary
separates new convenience work rather than retroactively removing old interfaces.

## Change flow

1. Diagnose a shared parser/generator defect on core, add its failing contract,
   fix it there and complete the applicable acceptance checks. Backport to main
   only when the fix applies to its porting scope and has evidence there.
2. Merge accepted core fixes forward into ergonomics. Keep ergonomics-only fixes
   and APIs on the child; do not merge that entire branch back into core or main.
3. Before accepting a core change, keep its CLI build, normal/default/Logos specs,
   relevant generated runtime checks and isolated inventory passing. Ergonomics
   must pass those checks plus its own public API consumers.
4. Keep vendor pins and parity counts independent of native conveniences. Use
   real Porting for any ledger mutation. Preserve the shared root store/stash;
   use the configured branch ledger and the documented fresh-clone audit workflow.

`feat/crystal-idiomatic-generator` preserves the earlier published integration
history through `a51cb13`; it is not the ongoing core or ergonomics work queue.
The new branches preserve that history without force-pushing or deleting it.
Canonical current status and ordered work remain in each branch's `plans/parity.md`.

Whole-feature publication to main is separate from this branch separation and
requires explicit authorization. The prior main permission covered only the
reviewed Command repair stack. Branches provide workflow boundaries, not hosted
branch-protection rules; no GitHub protection settings are changed here.

[Branch separation and build evidence](receipts/branch-separation/README.md).
