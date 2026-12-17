# Chiasmus discovery recheck

Status: **complete diagnostic check**, 2026-12-03. Parser migration remains blocked.
Historical snapshot; current tooling work and successor CLI checks live in
[Phase 4 porting adoption](porting-adoption.md). The resolver re-audit remains deferred.

## Toolchain and scope

The canonical installed cross-language Crystal parity skill's online resolver
selected the verified `darwin-aarch64/v0.3.4` release. The discovery binary SHA-256
is `4428fc9c11c6239c7f77ed0508266cb703aeebd34087a7b96e4c3c2cf93d7fa1`.
Strict preflight reports `PARITY_DISCOVERY_BACKEND=chiasmus-tree-sitter`.
Both candidate manifests' metadata confirm that backend, include path `.` and
no exclusions over the pinned `lrama/` checkout. Candidates were written under
`temp/chiasmus-check/`; the curated ledger and baseline manifests are unchanged.

## Results

| Check | Result |
| --- | --- |
| Strict Ruby Tree-sitter preflight | Pass |
| Curated kind vocabulary | Pass; no emitted declaration kinds dropped |
| Raw discovery | 254 classes, 195 interfaces, 691 methods |
| Native source manifest | 1,100 rows: 252 classes, 190 interfaces, 658 methods |
| Regex source baseline | 1,294 rows: 253 classes, 191 modules, 791 methods, 42 constants, 17 functions |
| Native test manifest | 40 helper declarations: 2 classes, 5 interfaces, 33 methods; zero `test` rows |
| Regex test baseline | 453 `test` rows |
| Ruby facts | 182 files scanned; zero `defines/5` facts |
| Ruby typed declaration export | Rejected: supports Java, Crystal, Go and Rust |

The installed skill now includes `interface` in Ruby's curated kinds, fixing
the previous filtering loss of 195 module captures. Raw discovery additionally
emits 3,237 auxiliary rows (`definition.module`, `definition.import`, and
`reference.call`), intentionally excluded by the kind gate.

Only 365 source IDs are identical between candidates: 929 regex-only and 735
native-only IDs require review. These are identity differences, not a count of
missing implementations. Native module kinds and qualified method identities
differ from regex. The absence of RSpec test rows and Ruby definition facts
prevents replacing the current inventory or using reconciliation as signoff.
An exit-zero preflight or facts command alone does not establish usable coverage.

## Reproduce

From the repository root, using the canonical installed skill:

```bash
make inventory-preflight
make lint
make test
make inventory
PORT_PARSER=tree-sitter make inventory-preflight

mkdir -p temp/chiasmus-check
parity_skill_dir="$HOME/.agents/skills/cross-language-crystal-parity"
export CHIASMUS_TOOLCHAIN_OFFLINE=1
export PORT_PARSER=tree-sitter
"$parity_skill_dir/scripts/generate_source_parity_manifest.sh" \
  . temp/chiasmus-check/ruby_source.tsv lrama ruby
"$parity_skill_dir/scripts/generate_test_parity_manifest.sh" \
  . temp/chiasmus-check/ruby_test.tsv lrama ruby
python3 "$parity_skill_dir/scripts/check_kind_vocabulary.py" --scan ruby=lrama

chiasmus_toolchain_dir="$(python3 "$parity_skill_dir/scripts/resolve_toolchain.py" \
  --require-capability discover.tree-sitter)"
"$chiasmus_toolchain_dir/chiasmus-discover" \
  --language ruby --dir lrama --parser tree-sitter > temp/chiasmus-check/discovery.tsv
"$chiasmus_toolchain_dir/chiasmus-facts" \
  --language ruby --dir lrama > temp/chiasmus-check/facts.pl
```

Candidate generation refuses to overwrite existing outputs by default; use a
fresh scratch destination for subsequent runs. The online preflight must run
before selecting offline mode to check for a newer compatible release.

Regression gates passed: lint (154 files), test (889 examples), and regex
inventory (1,294 declarations / 453 tests). No runtime or reference source changed.

Next tooling work: repair Ruby test discovery and facts extraction, then review
candidate coverage and ID mapping before migrating the curated ledger. Continue
using `PORT_PARSER=regex` for ordinary inventory checks.
