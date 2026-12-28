# Using generated parser results

`parse_result(lexer)` returns the value, status and diagnostics of one parse.
Use it on the same parser instance you would use for `parse(lexer)`:

```crystal
parser = MyParser.new
outcome = parser.parse_result(MyParserLexer.new(input))

if outcome.success?
  value = outcome.value
  # Use the accepted start rule's semantic value here.
else
  outcome.emit_diagnostics(STDERR, "input.txt")
end
```

Replace `MyParser` and `MyParserLexer` with the generated names. When a grammar
declares a start type such as `Document`, `outcome.value` has type `Document?`;
it keeps the same type as `parser.result`. Pass parser and lexer parameters to
their constructors as usual. The method does not construct a lexer, read an IO
or suppress exceptions from lexers and semantic actions.

| Member | Meaning |
| --- | --- |
| `status` | Original `parse` status: zero for acceptance, one for rejection |
| `accepted?` | Whether the parser accepted, including after recovery |
| `success?` | Accepted with no Error or Bug diagnostic; warnings are allowed |
| `value` | Accepted start value, or nil on rejection |
| `diagnostics` | Codespan diagnostics captured for this parse |
| `diagnostic_source` | Source text supplied by the lexer, when available |

Check the predicates rather than the value's truthiness: both `nil` and `false`
can be valid semantic values. A recovered accepted parse can return a value and
still have `success? == false`. Applications that use partial recovered results
can branch on `accepted?` and inspect the diagnostics explicitly. Custom error
callbacks that do not record diagnostics cannot be detected by `success?`.

Earlier outcomes keep their status, value and diagnostics when the parser is
reused. Diagnostic arrays, label arrays and note arrays are copied; caller edits
to these containers do not affect the parser. Semantic objects and source Strings
retain identity. Mutating an AST or source String through another reference is
therefore visible through the outcome. The outcome's own diagnostics remain
mutable; `success?` examines their current contents.

`outcome.render_diagnostics("input.txt", config)` returns formatted text;
`outcome.emit_diagnostics(io, "input.txt", config)` writes it. Both accept the same
optional Codespan configuration as the corresponding parser methods and use the
captured source, so they still work after parser reuse.

The existing `parse(lexer) : Int32`, `parser.result`, diagnostics and lifecycle
callbacks keep their behavior. This is a native Crystal convenience; it adds no
Ruby parity claim.

Run `make spec-parse-result` for the maintained generated-parser examples. Its
[consumer](../spec/fixtures/parse_result/consumer.cr) includes compile-time type
checks and recovery/parameter controls.
