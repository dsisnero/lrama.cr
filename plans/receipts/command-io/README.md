# Command IO review evidence

Pinned source: ruby/lrama `v0.8.0-193-g6e5d75d9`
(`6e5d75d9679195e0973e87b7d0736da0dfb6549c`).

Review based on main `c4155c4`, in isolated `fix/command-io-ownership`.
[Scope, source contracts and queued handoff](../../parity/command-io-contracts.md).
Selected stashed candidate probes were independently rerun; the original stash,
feature checkout and root shared ledger were preserved. Unrelated iCalendar and
token-name changes are excluded.

- [Red](red.txt): five specs, two failures before production changes.
  [Generated compile Red](red-generated-compile.txt): successful CLI output contains
  an illegal digit-leading class name. [Green](green.txt): nine focused specs pass.
- [Fresh verification](verify.json) and [effective configuration](effective-config.json):
  eleven complete source/default/Logos observations each, all 33 pass with zero skips;
  eligible true. Exact exception boundaries (nine each), four actual CLI failures per
  implementation and generated parses are separate integration checks, excluded from
  those receipt counts. The profile covers the checks and their declared inputs.
- [Gate hashes and results](gates.json): lint 223 files; default/Logos 1,626 specs each;
  Command IO, CLI lifecycle (55 shared, 15 option boundaries, 17 actual CLI workflows,
  ten CLI boundaries, sixteen native generated parsers), CLI report (70 shared, five
  boundaries), unchanged upstream Command specs, preflight and real SQLite inventory.
  Command IO separately executes two source C and twelve native consumers.
- [Reconciliation summary](reconciliation.json) retains partial extraction and 853
  missing-signature diagnostics; source-only Ruby discovery does not prove runtime
  parity. Known inventory warnings remain 17.
- `update-*-request.json`, `update-*-preview.json` and `update-*.json` archive real
  revision-checked Porting updates in this fresh project's revisions 0 through 3.
  Read/run/render rows remain partial. No complete mutation was applied. Counts stay
  244 ported / 1,449 partial / 248 intentional divergence / 41 skipped / 0 missing.

Verification required regular dependency directories; top-level locked sources were
copied locally without recursive dependency links (316 source files byte-identical).
This does not update dependency pins. Porting uses its documented private staging
cache; ordinary builds were sequential with the root cache and TMPDIR under temp/.
Homebrew Ruby lacks SimpleCov and the moving mise latest is 4.1 without RSpec; the
unchanged source spec ran successfully with the installed mise Ruby 4.0.10 instead.
Archived receipts identify this checkout; a fresh store must reverify its own identity.
