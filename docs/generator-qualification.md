# Supported generator qualification

C6 is complete at the scope below. The canonical status and next task are in
[the parity plan](../plans/parity.md#where-we-are); execution evidence is in
[the qualification receipts](receipts/product-qualification/README.md).

The matrix keeps grammar language (`.y` / `.crg`), grammar frontend (default /
Logos), generated lexer backend (default / Logos), LR mode and LAC mode separate.
Changing the grammar frontend does not select a generated lexer backend.
Executables verify generated-backend identity and current LAC configuration;
the independent native oracle verifies its compiled grammar frontend too.

The supported LR/LAC cells are LALR and IELR with `none` or `full`, and PSLR
with full LAC. PSLR defaults to full LAC; explicit disabling or unrecognized
`parse.lac` values reject during grammar validation. Existing full aliases
(`full`, `true`, `1`, `yes`, `on`, case/space insensitive) remain accepted.
The pinned main comparator `c4155c4` predates LAC and supplies ordinary non-LAC
traces; it is never described as exercising full LAC.

Logos-generated lexers support `INITIAL` only. Other declared states reject
compilation, and explicit token-profile requests reject at runtime. Successful
ordinary fallback parsing with Logos under a PSLR parser is a compatibility
control, not evidence for general PSLR profile-scanner equivalence. The matrix
records those cells as `fallback_control`, separately from supported passes and
explicit `unsupported` rejections. The default generated lexer supplies the
profile-aware PSLR scanner and supports multiple lexer states.

Maintained interaction fixtures combine recovery, predicates, explicit error
reductions, repair tokens, native object/struct values, common/parse/lex params
and hooks. Primitive checks require `Int32` (including its maximum and checked
overflow), `Float64` precision, `String` and `Bytes`, plus UTF-8 byte spans,
repeated EOF and malformed-input diagnostic ranges. Native `.y` built-in
converters and explicit `.crg` conversion actions have different exception
classes on integer overflow; both reject out-of-domain input. These probes do
not promise arbitrary integers, Unicode character-class semantics, or ownership
of byte-slice storage. Stateful fixtures combine struct values, parse params, recovery and complete
shift/error/action hooks, switching the lexer after delivered tokens;
the maintained `.crg` integration also exercises converter-driven transitions.

The exercised native `.y` conversion kinds have these concrete types:

| Kind | Value type |
| --- | --- |
| `int` | `Int32` |
| `float` | `Float64` |
| `string` | `String` |
| `symbol` | `String` |
| `slice` | `Bytes` |

```sh
export CRYSTAL_CACHE_DIR="$PWD/.crystal-cache"
mkdir -p temp/qualification-tmp
export TMPDIR="$PWD/temp/qualification-tmp"
make spec-product-smoke  # required by make spec-crg
make spec-product-matrix # expanded interaction and boundary matrix
# Start from an installed branch checkout and an absent destination:
git clone --shared --no-hardlinks --no-checkout . temp/c6-main
git -C temp/c6-main checkout c4155c40cca72ae039ac2c4a948103455e744b2f
# Both versions use the same locked dependencies and compiler:
ln -s ../../lib temp/c6-main/lib
python3 scripts/audit/product_qualification.py ordinary --baseline temp/c6-main
python3 scripts/benchmarks/product.py temp/c6-main
```

Performance starts only after matching status/result/action/error-token-offset
observations. Raw diagnostic records retain pinned main's numeric token names
and missing labels versus current readable names and byte labels. The benchmark
checks that exact presentation boundary and compares actual error-token locations
on both versions; unexpected message or position differences still fail.
Timings use native `.y`, the default grammar frontend and default generated
lexer; frontend/backend compatibility is exercised separately by the matrix.
Fresh-process generation does not mean purged OS or filesystem caches.
Warm generation discards the first of four rounds. Cold parsing uses three
fresh processes per grammar and records the first checked parse, excluding
process startup. Warm release parsing uses 100
warmups and three runs of 2,000 checked parses. Actions and assertions remain in
timed loops. Allocation/state/table/source/input sizes accompany observations. Packed table
entries and the payload of eight Int32 parser tables are reported; object
overhead and scanner/profile auxiliary-table payloads are outside that size metric.
PSLR measurements are current-only because pinned main has no PSLR comparator.
Small fixed workloads and one host do not establish universal equivalence,
capacity limits or a speed improvement. Scoped acceptance is recorded in the receipts.
