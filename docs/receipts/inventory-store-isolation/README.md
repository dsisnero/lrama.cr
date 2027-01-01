# Configured inventory store isolation

This maintenance repair is confined to the ergonomics branch and lrama.cr's
configuration/wrapper. Chiasmus discovery and the real Porting engine are unchanged.
The U0 vendor update and its 330 pending stale claims remain open.

## Cause and Red/Green

The preserved root `plans/project` store exports the same 1,982 IDs, baseline
metadata and statuses as the committed seed. Only notes and references on four
partial rows differ: Command read_input/render_output/run and Output render.
The committed export includes later Command IO/naming and C1 evidence. Git changes
tracked exports between branches but does not synchronize ignored SQLite stores.

The wrapper previously forced `plans/project` and `plans/receipts-local`, ignoring
the inventory path in `porting.json`. Fresh baseline gates reproduce the known
mismatch. After selecting `plans/ergonomics/project` but before the wrapper fix,
[Red](red.txt) still reports that mismatch and the configured store is absent.
After the fix, real Porting initializes only the absent configured store from the
unchanged committed seed; [Green](green.txt) passes 1,982 rows with 17 known provider
warnings. No decision/status is hand-edited or newly certified.

The wrapper now honors relative or absolute configured project paths, places
receipts beside that project and uses those exact paths for initialization and
all forwarded operations. Explicit directory overrides used by isolated adoption
remain supported. Eight maintained path assertions run in `inventory-preflight`.
The real SQLite isolation regression runs in normal `make inventory`: it uses a
spaced fixture path, bootstraps and audits all rows, changes notes only through
revision-checked Porting update, then proves existing drift rejects without
reset and that preserved fixture stores remain unchanged. Its temporary stores
are independent of both the active and preserved real stores.

## Acceptance and preservation

[All six serial gates](gates.json) pass: preflight/path assertions, lint 283,
default/actual Logos 1,930 each, generated lexer checks, normal inventory including
real SQLite isolation, and build. [Preservation evidence](preservation.json)
and the [real active-store export receipt](export.json) confirm unchanged counts
and complete equality to the committed export. [Fresh committed-clone commands](fresh-clone.json) and [output](fresh-clone-inventory.txt)
pass the same inventory gate with no pre-existing ledger: only the configured
branch project/receipts are initialized, the old default store remains absent,
and the clone tree stays clean. [Tested code hashes](fresh-clone-code.json)
match the final implementation; subsequent changes only archive this evidence.
The preserved project/receipt database bytes and original stash ref are checked
before and after. Canonical export, vendor pins and all status counts stay fixed.
The active store has a new project identity; historical exported completion
claims retain their existing evidence boundaries and require reverification
before new completion claims, as for every fresh clone.

Current branch ledger: `plans/ergonomics/project`; receipts:
`plans/ergonomics/receipts-local`. Both are ignored. The old `plans/project` and
`plans/receipts-local` remain preserved in place. Daily commands are unchanged.
The next product task remains the queued U0 type-declaration registry packet.
