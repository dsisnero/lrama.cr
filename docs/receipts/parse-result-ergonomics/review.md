# Scoped E1 review

- Production delta: one required runtime result type and one wrapper method in
  ParserCore. The existing parse body, generated templates, tables, lexer code and
  naming policy are unchanged. The wrapper calls parse once, then captures result.
- Return type inference is deliberate: the generated subclass result accessor
  narrows the declared start type. Exact generic consumer assignments compile for
  custom AST and nullable Bool; fixing the wrapper to the full V union would lose
  that ergonomics contract.
- Ownership: diagnostics and their mutable label/note arrays are copied, while
  semantic objects and source Strings are retained. The user guide states these
  limits and that outcome diagnostics remain mutable. Existing parser diagnostics
  and legacy parse callers keep their behavior.
- Acceptance versus success: errors can accompany accepted recovery. Nil/false
  are values, not status signals. Custom callbacks that omit diagnostics cannot
  be detected by success?; this limitation is documented.
- Exceptions are not intercepted by the wrapper. Real generated lexer and action
  exception controls, followed by parser reuse, cover that boundary.
- Tests are maintained normal specs and a generated consumer target now required
  by spec-crg. Existing C1-C6 dependencies and all old assertions are retained.
- No vendor, dependency pin or ledger export/status changes. Root shared-store
  mismatch is preserved and reported separately from fresh isolated inventory.
