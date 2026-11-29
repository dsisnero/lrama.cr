# Initial parity audit

**Archived b5eba1e baseline evidence.** The current vendor is `6e5d75d`;
use [the upgrade plan](upstream-upgrade.md) for current contracts and ordering.

Audited 2026-11-27 against `ruby/lrama`
`b5eba1e35c19ad0911b486fe31acf16f4217b7da` (`v0.7.1-11-gb5eba1e`).
This audit compares existing code; it does not certify a completed port feature.
Current work and next steps live in [the plan](../parity.md).

## Evidence and decisions

| Area | Existing evidence | Remaining contract work |
| --- | --- | --- |
| Bitmap | `src/lrama/bitmap.cr`; paired ordering probe below | `Set(Int32)` replaces Ruby integer bitset; ascending output order differs; no direct bitmap specs |
| Digraph | `src/lrama/digraph.cr`; paired two-node cycle probe | Dedicated graph characterization specs, including empty, disconnected, and multi-SCC graphs |
| Counter | `src/lrama/grammar/counter.cr`; `spec/grammar_counter_spec.cr`; paired increment probe | Int32 boundary behavior versus Ruby arbitrary-precision Integer |
| Precedence | `src/lrama/grammar/precedence.cr`; reporter smoke coverage | Direct comparison/usage contracts; eager empty arrays versus lazy nil readers |
| Reference | `src/lrama/grammar/reference.cr`; `spec/lexer/token/user_code_spec.cr` | Mutable Ruby Struct versus Crystal value-copy behavior and getter-only fields |
| Type | `src/lrama/grammar/type.cr`; paired equality probe | Upstream value equality is absent; regex inventory does not contain `==` |

All 32 existing ledger rows from these six source files are `partial` with
concrete file references. Reopened `Lrama`/`Grammar` namespace rows describe
only that file's fragment. None certifies the entire namespace or API. Remaining
1,027 declaration rows and all 201 test-manifest rows remain unaudited `missing`.
Generated manifests are unchanged. File references prove existence, not semantics.

The regex extractor also assigns misleading owners in some IDs, for example
`Grammar.increment` in `counter.rb` and `Lrama.compute` in `digraph.rb`.
The source path and direct source inspection establish identity in this audit;
keep those IDs stable until a reviewed parser migration.

## Reproduce the paired probes

Run from the repository root; these use existing implementations and do not
modify reference submodules. Ruby Type inputs use scalar placeholders because
its constructor does not require specific token classes; the Crystal probe
uses shared token objects to test the same equal-fields contract.

```bash
ruby -I lrama/lib -r lrama/bitmap -r lrama/grammar/type \
  -r lrama/grammar/counter -r lrama/digraph -r set <<'RUBY'
p Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([6, 4]))
a = Lrama::Grammar::Type.new(id: :id, tag: :tag)
b = Lrama::Grammar::Type.new(id: :id, tag: :tag)
p a == b
c = Lrama::Grammar::Counter.new(3)
p [c.increment, c.increment]
p Lrama::Digraph.new([1, 2], {1 => [2], 2 => [1]},
  {1 => Set[1], 2 => Set[2]}).compute.transform_values { |v| v.to_a.sort }
RUBY
```

```bash
CRYSTAL_CACHE_DIR="$PWD/.crystal-cache" crystal eval <<'CRYSTAL'
require "./src/lrama"
require "./src/lrama/bitmap"
require "./src/lrama/digraph"
p Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([6, 4]))
f = Lrama::Lexer::GrammarFile.new("probe.y", "id <tag>")
l = Lrama::Lexer::Location.new(f, 1, 0, 1, 8)
id = Lrama::Lexer::Token::Ident.new("id", l)
tag = Lrama::Lexer::Token::Tag.new("<tag>", l)
p Lrama::Grammar::Type.new(id, tag) == Lrama::Grammar::Type.new(id, tag)
c = Lrama::Grammar::Counter.new(3)
p [c.increment, c.increment]
p Lrama::Digraph(Int32, Set(Int32)).new([1, 2], {1 => [2], 2 => [1]},
  {1 => Set{1}, 2 => Set{2}}).compute.transform_values { |v| v.to_a.sort }
CRYSTAL
```

| Probe | Ruby result | Crystal result |
| --- | --- | --- |
| Bitmap order | `[4, 6]` | `[6, 4]` |
| Type equality | `true` | `false` |
| Counter sequence | `[3, 4]` | `[3, 4]` |
| Digraph cycle | Both nodes map to `[1, 2]` | Both nodes map to `[1, 2]` |

## Discovery and reconciliation limitations

The canonical regex inventory checks pass for 1,059 declarations and 201 tests.
Native discovery preflight passes with cached Chiasmus `v0.3.4`, reporting
`PARITY_DISCOVERY_BACKEND=chiasmus-tree-sitter`. The release check could not reach
GitHub; these findings apply to that cached version, not a newer release.

The canonical kind audit on `lrama/lib` exits 1: 855 declarations, 1,505 auxiliary
rows ignored, and 109 `interface` rows dropped by the curated Ruby vocabulary.
This is a native candidate finding, not evidence that the regex ledger contains
those declarations. Review module/interface mapping and operator coverage before
changing parser modes. Reproduce with the installed skill:

```bash
PARITY_SKILL_DIR="${HOME}/.agents/skills/cross-language-crystal-parity"
CHIASMUS_TOOLCHAIN_OFFLINE=1 \
  "${PARITY_SKILL_DIR}/scripts/verify_skill_install.sh" . ruby tree-sitter
CHIASMUS_TOOLCHAIN_OFFLINE=1 python3 \
  "${PARITY_SKILL_DIR}/scripts/check_kind_vocabulary.py" --scan ruby=lrama/lib
```

Canonical reconciliation scanned 133 Ruby files but emitted zero `defines/5`
facts. It produced zero map rows and 1,059 `no_facts` divergence rows while
exiting zero. That output is unusable as a coverage measure; no mapping or
completion conclusion is accepted from it. The separate Crystal facts were
nonempty. Reproduce into scratch space:

```bash
PORT_RECONCILE_CACHE_DIR="$PWD/temp/chiasmus-cache" \
PORT_RECONCILE_OUT=temp/parity-reconcile \
CHIASMUS_TOOLCHAIN_OFFLINE=1 \
  "${PARITY_SKILL_DIR}/scripts/reconcile_parity.sh" . lrama ruby src
rg '^defines\(' temp/parity-reconcile/source_facts.pl
```

A zero source-fact count on this nonempty Ruby tree must block automated mapping.
Fix or replace Ruby facts extraction and rerun this audit before adopting native
reconciliation. Raw exploratory bundles stay in ignored `temp/`.

Full upstream RSpec validation is unverified: `bundle check` in `lrama/` could
not reach `index.rubygems.org`. The paired Ruby probes require only the checked-in
modules and Ruby's standard library. See the top-level plan for gate results.

## Verification outcome

- `PORT_REQUIRE_FILE=1 PORT_REF_STRICT=1 make inventory` passes for the edited
  ledger and unchanged source/test manifests.
- A scratch ledger with an intentionally missing `crystal_refs` file is rejected
  by the canonical checker (exit 2), confirming the reference guard is active.
- Formatting and `crystal build --no-codegen src/lrama/main.cr` pass.
- `make test` passes: 81 examples, zero failures/errors/pending.
- `make lint` retains the 14 pre-existing findings recorded in the plan.
- Canonical `verify_parity_adversarial.sh` exits 1: upstream `bundle exec rspec`
  cannot load the missing `memory_profiler` dependency. Before that failure it
  reports `status complete`, `complete_count 0`, `incomplete_count 0`. Reject
  that zero-item result because Ruby facts extraction is empty. No full parity
  signoff is claimed.
- An independent reviewer agent could not run because its usage limit was
  reached; the canonical adversarial command and direct source review were
  performed in the main session. Independent signoff remains outstanding.

Reproduce the canonical signoff attempt from the repository root:

```bash
PORT_PARSER=regex CHIASMUS_TOOLCHAIN_OFFLINE=1 \
CHIASMUS_CACHE_DIR="$PWD/temp/chiasmus-cache" \
  "${PARITY_SKILL_DIR}/scripts/verify_parity_adversarial.sh" . lrama ruby \
  'make test' 'bundle exec rspec'
```
