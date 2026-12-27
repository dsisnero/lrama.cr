require "./parser"

actual_backend = {% if flag?(:use_logos_generated_lexer) %} "logos" {% else %} "default" {% end %}
raise "Wrong generated backend" unless ARGV.shift? == actual_backend

raise "Integer type/limit changed" unless ParserLexer.new("2147483647").next_token.value.as(Int32) == Int32::MAX
raise "Float precision changed" unless ParserLexer.new("1.23456789012345").next_token.value.as(Float64) == 1.23456789012345
begin
  ParserLexer.new("2147483648").next_token
  raise "Out-of-domain integer accepted"
rescue OverflowError | ArgumentError
  # Native .y int conversion checks arithmetic; explicit .crg to_i32 checks text.
end

input = "12 1.25 é word xy"
lexer = ParserLexer.new(input)
expected_spans = [{0, 2}, {3, 7}, {8, 10}, {11, 15}, {16, 18}]
expected_spans.each do |start, finish|
  token = lexer.next_token
  raise "Wrong Unicode byte span" unless {token.byte_start, token.byte_end} == {start, finish}
end
raise "Missing EOF" unless lexer.next_token.sym == Parser::YYEOF
raise "Unstable EOF" unless lexer.next_token.sym == Parser::YYEOF
parser = Parser.new
raise "Valid input rejected" unless parser.parse(ParserLexer.new(input)) == 0
value = parser.result || raise "Missing accepted struct result"
raise "Primitive conversion changed" unless value.integer == 12 && value.number == 1.25 && value.word == "éword" && value.bytes == Bytes[120, 121]
puts "Int32=12 Float64=1.25 String=éword Bytes=7879; Unicode spans and repeated EOF pass"

parser = Parser.new
raise "Malformed input accepted" unless parser.parse(ParserLexer.new(input + " ?")) != 0
label = parser.diagnostics.first.labels.first
raise "Wrong diagnostic byte span" unless label.range.begin == 19 && label.range.end == 20
puts "malformed diagnostic byte span=19...20"

if actual_backend == "logos"
  begin
    ParserLexer.new("12").next_token(Lrama::Runtime::TokenProfile.new([Parser::YYSYMBOL_I]))
    raise "Unsupported profile request succeeded"
  rescue error
    raise "Wrong profile rejection" unless error.message == "Logos generated lexer does not support token profiles"
  end
  puts "explicit Logos profile request rejected"
end
