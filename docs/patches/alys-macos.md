# Alys macOS compatibility patch

- Upstream: [refi64/alys](https://git.sr.ht/~refi64/alys), v0.2.0,
  `bfe5e12783182b2ac72919e117289baade34aea6`.
- Fork: [dsisnero/alys](https://github.com/dsisnero/alys), branch
  [`codex/macos-compatibility`](https://github.com/dsisnero/alys/tree/codex/macos-compatibility).
- Pinned fix: [`f614736`](https://github.com/dsisnero/alys/commit/f614736f127f807e94f6df375f9b411c67da3f91).
- Disposable workspace: `temp/alys/`; installed `lib/` remains ignored.
- Upstream submission: not sent; the draft below is ready for review.

## Reproduction and fixes

On macOS arm64 / Crystal 1.22.3, unmodified `shards install` fails because
`detect_libunwind.sh --print-code` exits 1 outside Linux. Fixing that reveals
references to removed `Exception::CallStack` DWARF class variables. The fork
returns success for the non-Linux no-op and uses Crystal's allocation-free
DWARF lookup methods with normalized instruction addresses. It retains macOS's
default name backtraces and supports full source-line tracing.

Additional failing checks exposed:

- `Alys.enabled?` calls a missing method.
- A backtrace limit of two emits three frames; zero also emits a frame.
- Permanent write errors retry forever because errno comparison assigns a value.
- A global recursion flag treats simultaneous allocations as nested callbacks.
- Exact byte-sampling thresholds skip the allocation at the boundary.

These now pass. The fork serializes event writes without allocating or entering
the Fiber event loop, uses a thread-local recursion flag, retains UInt32 source
lines instead of narrowing to UInt16, replaces deprecated monotonic reads with
elapsed `Time.instant` spans, and aligns manifest/runtime versions at 0.2.1.
The original deliberately failing placeholder spec is replaced with actual
API/protocol checks.

## Validation

In the fork:

```bash
crystal tool format --check src spec
crystal spec
sh tools/test_detect_libunwind.sh
python3 tools/test_tracing.py
```

Three unit specs pass. Integration covers all four backtrace modes; JSON, pprof,
and folded-stack output; limits 0/1/2; generated source lines above 65,535;
800 allocation/reallocation/free sequences from four native threads; exact
sampling; and fail-fast invalid-descriptor writes. The latter deliberately
aborts a subprocess. The normal postinstall builds the release converter.

In lrama, `make spec-alys` parses an expression grammar and computes six states
under tracing, then validates all three converter outputs. Standard lint, specs,
and regex inventory gates remain required. Platform execution coverage is macOS
arm64 with Crystal 1.22.3; Linux runtime behavior has not been validated here.
Raw-address postprocessing on PIE macOS retains upstream's documented limitations;
the tested macOS tracing modes for named attribution are `name` and `full`.

## Upstream submission draft

**Subject:** Fix macOS installation and current-Crystal allocation tracing

Alys v0.2.0 fails during postinstall on macOS because the libunwind probe returns
an error for non-Linux systems. Current Crystal also removed the DWARF fields
used by the recorder. The linked commit restores installation and tracing on
macOS arm64 / Crystal 1.22.3, preserves allocation-free hooks, and adds real
recorder/converter tests. It also fixes bounded stacks, permanent write retries,
concurrent event writes, 32-bit source lines, and exact sampling thresholds.

Reproduce with the commands above. Review the commit and regression fixtures at
the linked fork. The commit can be exported with `git format-patch -1 f614736`
from the fork for submission to the upstream maintainer's preferred channel.

## Initial regex-automata allocation evidence

The optional Logos grammar lexer was profiled with the same six-state expression
grammar. This is a cold, one-shot run, including lazy DFA construction. Alys used
`full` backtraces, a 24-frame limit, and `bytes:65536` sampling. The trace recorded
545 allocation, 37 reallocation, and 461 free events; these are sampled events,
not total allocation counts or retained-memory measurements. Inclusive stack
counts overlap and must not be added together.

Of the 582 sampled allocation/reallocation events, 575 include `compile_dfa`.
Source inspection against regex-automata 0.2.1 confirms these candidates:

| Frame | Inclusive samples | Evidence / candidate |
| --- | ---: | --- |
| `dfa.cr:1564` | 97 | A fresh `Set(StateID)` is created per byte-class transition; evaluate reusable scratch storage. |
| `dfa.cr:1660` | 126 | Calls `epsilon_closure_with_look` on each transition. |
| `nfa.cr:2483` | 35 | Each closure creates a stack using `states.to_a`. |
| `nfa.cr:2484` | 88 | Each closure creates a new `Set(StateID)`; consider caller-provided stack/closure scratch with explicit ownership. |
| `dfa.cr:1674` | 119 | Calls `add_dfa_state`; inspect canonicalization/interning allocations before changing it. |

The concrete first candidate is reusable epsilon-closure scratch state, with
care to preserve state ownership and look-around behavior. No regex-automata
code was changed. This trace does not establish a steady-state matching hotspot
or quantify the savings from any proposed change; that needs a separate measured
benchmark and parity checks.

Reproduce from lrama's root after dependency installation:

```bash
export CRYSTAL_CACHE_DIR="$PWD/.crystal-cache"
crystal build -Duse_logos_lexer scripts/audit/alys_smoke.cr -o temp/alys-host-logos
ALYS_TRACING=file:temp/lrama-logos-sampled.alys ALYS_BACKTRACE_TYPE=full \
  ALYS_BACKTRACE_LIMIT=24 ALYS_SAMPLE_INTERVAL=bytes:65536 temp/alys-host-logos
bin/alys_converter temp/lrama-logos-sampled.alys temp/lrama-logos-sampled.json
```

The raw traces live under ignored `temp/`; the observations and commands above
are the durable evidence. An earlier unsampled Logos run was interrupted due
to profiling overhead and is not used for these counts.

## Imported regex-automata fix

The profile observations above describe the old v0.2.1 baseline. The subsequent
upstream change `05d9cbf` reuses a build-local transition set and removes an
unordered epsilon closure used only to check emptiness. Ordered closures and
interned state ownership remain in the builder. Its follow-up `f950388` records
upstream measurement evidence. lrama now selects
`f9503880537e50b90b57148f15268c1f90faae39` via tracked `shard.override.yml`.

This is an imported runtime DFA-construction fix, not a local regex-automata patch
or a claim that all allocation candidates are resolved. The sampled counts above
must not be presented as post-fix measurements. A fresh host performance comparison
is separate work; correctness and integration gates validate the dependency update.
