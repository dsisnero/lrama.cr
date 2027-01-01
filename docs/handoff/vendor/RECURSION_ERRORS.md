# Complete bounded U0 component: inline validation diagnostics

Implementation is in `temp/vendor-main-update` on `chore/vendor-main-update`;
root ergonomics mirrors documentation only. Source stays frozen at `15a5a018`;
canonical vendor/export remain `6e5d75d`, root store/stash preserved.
[Red/Green, integration and real Porting evidence](../../receipts/vendor-inline-recursion/README.md).

Ordered cycle paths and actual reference sites now match source. Validation tracks
used parameters in caller scope, preserves discarded/nested noncycles and supports
the source start-symbol rejection and error categories. Dynamic substitution guards
retain exact call sites. The 200-symbol limit is unchanged; no unreachability or
global witness-minimality claim follows from a limit. Standalone validator flags
do not implement compiler-wide no-inline mode; other native boundaries remain.

One exact injected-cycle Red turns Green, followed by 125 complete paired records
(including 58 CLI workflows), normal/default/Logos and full generated/runtime
acceptance. The named registry adapter is removed and its complete assertion retained.
Seven bounded rehearsal contracts are current; 330 stale claims remain pending.
Next: [type declaration registry](TYPE_DECLARATIONS.md). U0/full assessment, canonical
migration and main→core→ergonomics acceptance remain open; E2 stays paused.
