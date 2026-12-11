# State lookahead materialization and cache isolation — active next area

Baseline: ruby/lrama `6e5d75d9679195e0973e87b7d0736da0dfb6549c`.
Continue the existing native state engine. [Predecessor origins](ielr-predecessor-origins.md),
[annotation paths](ielr-annotation-paths.md), [transitions](ielr-state-transitions.md)
and [conflicts](state-conflicts.md) are complete at their documented boundaries.

## Reset handoff (2026-12-10)

Last implementation commit: `b8f00af`, pushed to `main`. The working tree was
clean after push. No materialization implementation or experiment has started.
Read `plans/parity.md` first, then this page; use the completed feature pages only
when their evidence is needed. Do not reconstruct the queue from chat history.

Resume with `git status`, `git log --oneline -10`, `make inventory-preflight`,
`make lint`, `make test`, and `make inventory`. Recorded native baseline:
165 lint files, 1,013 default/Logos specs; build, generated lexer integration,
Alys and regex inventory all pass. The four paired targets below also pass.

Start at `src/lrama/states.cr` (`bitmap_to_terms`, projections at `direct_read_sets`
through `la`, and conversion consumers in `compute_la`, `compute_always_follows`,
`compute_goto_follows`). Read `lrama/lib/lrama/states.rb#bitmap_to_terms` and
`lrama/spec/lrama/states_spec.rb` → `describe '#bitmap_to_terms'` (four source tests).
First add characterization specs for ordering, empty sets, separate grammars,
bitmap mutation after conversion, returned-array mutation and reconstruction.
Then choose a cache/ownership design from that evidence; do not prematurely share
mutable arrays or Set keys. Record any deliberate native API divergence.

Run the unchanged focused source tests without installing or updating dependencies:

```bash
cd lrama
GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 RUBYLIB=lib:spec \
  PATH="$HOME/.local/share/mise/installs/ruby/latest/bin:$PATH" \
  rspec spec/lrama/states_spec.rb --example bitmap_to_terms
```

The command above was verified during this handoff: four examples, no failures.
The locked bundle currently lacks rdoc/rexml/rbs-inline/psych/prism/terminal-table
versions; `bundle exec` cannot start. Direct installed-RSpec evidence is scoped,
not a successful locked/full upstream run. Leave `lrama/`, `racc/`, source pins,
dependency pins and regex inventory vocabulary unchanged. Scratch belongs in `temp/`.

## Ordered implementation

1. Read source `States#bitmap_to_terms` and its nearest specs: source memoizes
   frozen symbol arrays per grammar, including the empty set and reuse across
   lookahead reconstruction. Native conversion currently remaps each Bitmap.
2. Characterize native mutation/ownership boundaries before adding caching.
   Crystal Array(Symbol) is mutable; do not share writable cached results across
   reductions/reporting if a caller can alter another state's lookaheads. Preserve
   source order, grammar isolation and stable bitmap-key contents. Native Bitmap
   is a mutable Set, so it must not become an unprotected mutable cache key.
3. Adapt `direct_read_sets`, `read_sets`, `follow_sets`, `la` and reduction/follow
   consumers only as needed for correct materialization. Preserve native APIs or
   document a deliberate representation boundary with specs; do not add a second
   state engine or replace the established Set bitmap backend.
4. Keep the 28 origin, 26 annotation, 14 transition and 42 conflict comparisons
   green. Verify complete source/native contents and native mutation isolation,
   run required gates, update inventory/main handoff and commit the feature.

Regression commands: `make spec-origins`, `make spec-annotations`,
`make spec-transitions`, `make spec-conflicts`. At completion also run `make lint`,
`make test`, `make inventory`, `make build`, `make spec-logos`, and `make spec-alys`.
Update the affected ledger rows with real evidence; keep the main plan within
200 lines / 16,000 bytes (it is currently at the line limit). Commit feature,
specs, evidence and handoff together, then pull with rebase, push and verify status.

After this feature, inspect source `compute_goto_follows` and its adjacent specs:
it passes computed always-follow bitmaps directly rather than converting native
symbol arrays back to bitmaps. Continue remaining state/CLI/reporting work in the
upgrade order. Resolver re-audit stays deferred; correctness and runtime take
priority over memory. No quantitative speed claim without measurement.
