# Executable generator handoff evidence

This is test/plan preparation against `ca4cde6`, not a production repair.
[C2-C6 remain open](../../handoff/generator/START_HERE.md). No source behavior,
source pin, inventory export or parity status changes are included.

- [C2 full Red](c2-full.txt): all 80 configurations generate, compile and run;
  24 LAC/error-reduction combinations fail, 56 controls pass. Independent pure
  LAC controls pass (four examples). Fast target also reproduced its two failures.
- [C3 Red](c3.txt): three examples, two failures, ordinary replay control passes.
- [C4 Red](c4.txt): three examples; one wrong generated regex and one production
  ParseError (`@x requires locations`); ordinary-regex control passes.
- [C5 Red](c5.txt): six examples; four missing-nullability-diagnostic failures,
  two valid-pattern controls pass. All 61 formal native catalog results remain unknown.
- [Lint](lint.txt): 257 files pass, including opt-in fixtures. The explicit
  per-file filename-rule exemption keeps open contracts out of default discovery;
  it disables no behavioral assertions. Promote fixed seeds before phase closure.
- [Default specs](test.txt): 1,731 examples pass. Deferred Red is not counted as Green.
- [Root inventory](inventory-root.txt): preflight passes; audit reproduces the
  existing shared-store references to absent preserved/stashed Command-IO work.
  That store and stash are untouched. [Isolated inventory](inventory-isolated.txt)
  passes 1,982 rows with 17 known provider warnings, source pins and export equality.
  Snapshot: `git archive ca4cde6` plus working tracked/untracked changes, local
  reference clones at the same pins, independent bootstrapped SQLite store.

[Gate records and SHA256 hashes](gates.json) distinguish recipe/runner exit codes.
Logs are whitespace-normalized and ANSI color removed; hashes refer to these
committed logs. No fresh production-runtime qualification is claimed: this change
adds opt-in contracts/docs only. C1 expanded integration remains recorded in its
[existing receipt](../token-profile-correctness/README.md).

Next action: `make spec-correctness-c2`, then [C2's full exit checklist](../../handoff/generator/C2.md).
