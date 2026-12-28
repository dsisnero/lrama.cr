require "./result_ast"
require "./nullable"

context = [] of Int32
parser = ResultAst.new(context, 10)
lexer = ResultAstLexer.new("2;", context, "xx")
# Compile-time checks ensure the convenience does not erase the start type.
parsed : Lrama::Runtime::ParseResult(ResultNode?) = parser.parse_result(lexer)
node : ResultNode? = parsed.value
raise "typed result lost" unless parsed.success? && node.try(&.number) == 24
raise "semantic identity lost" unless parsed.value.same?(parser.result)
raise "initial action repeated" unless context == [10]
recovered = parser.parse_result(ResultAstLexer.new("?;", context, ""))
raise "recovery status changed" unless recovered.status == 0 && recovered.accepted?
raise "recovery errors hidden" if recovered.success?
raise "recovery value lost" unless recovered.value.try(&.number) == -1
raise "recovery diagnostic lost" unless recovered.diagnostics.size == 1
raise "snapshot changed after reuse" unless parsed.success? && parsed.value.try(&.number) == 24
message = recovered.diagnostics.first.message
parser.parse(ResultAstLexer.new("3;", context, "")).tap { |status| raise "legacy parse changed" unless status == 0 }
raise "saved diagnostic cleared" unless recovered.diagnostics.first.message == message
raise "saved source changed" unless recovered.diagnostic_source == "?;"
raise "rendering source lost" unless recovered.render_diagnostics("recovered.txt").includes?("recovered.txt")
output = IO::Memory.new
recovered.emit_diagnostics(output, "recovered.txt")
raise "render/emit differ" unless output.to_s == recovered.render_diagnostics("recovered.txt")
begin
  parser.parse_result(ResultAstLexer.new("999;", context, ""))
  raise "action exception swallowed"
rescue error : ArgumentError
  raise "action exception changed" unless error.message == "action sentinel"
end
raise "parser reuse after exception failed" unless parser.parse_result(ResultAstLexer.new("1;", context, "")).success?

nullable = Nullable.new
false_result : Lrama::Runtime::ParseResult(Bool?) = nullable.parse_result(NullableLexer.new("false"))
raise "false rejected" unless false_result.success? && false_result.value == false
nil_result : Lrama::Runtime::ParseResult(Bool?) = nullable.parse_result(NullableLexer.new("nil"))
raise "nil rejected" unless nil_result.accepted? && nil_result.success? && nil_result.value.nil?
rejected = nullable.parse_result(NullableLexer.new(""))
raise "rejection status/value changed" unless rejected.status == 1 && rejected.value.nil?
raise "rejection hidden" if rejected.accepted? || rejected.success?
raise "rejection diagnostic missing" unless rejected.diagnostics.size == 1
# Lexer/action exceptions retain their normal type and message.
begin
  nullable.parse_result(NullableLexer.new("?"))
  raise "lexer exception swallowed"
rescue error : Exception
  raise error if error.message == "lexer exception swallowed"
  raise "lexer exception changed" unless error.message.try(&.includes?("Unexpected character"))
end
puts "typed, recovery, reuse, params, nil, false, rejection and exception controls pass"
