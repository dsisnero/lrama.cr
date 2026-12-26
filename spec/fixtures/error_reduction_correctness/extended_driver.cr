require "./parser"
require "json"

class TrackingParser < Parser
  protected def on_error(token : ParserSemanticTypes::Token, expected_tokens : Array(String)?)
    trace << "error:#{token_name(token.sym)}:#{expected_tokens.inspect}"
    super
  end
end

class PredicateParser < Parser
  protected def predicate_rule?(rule : Int32) : Bool
    yyr1[rule] == Parser::YYSYMBOL_guard
  end
end

["a b", "a x c", "b d", "x", "a c", "a b c"].each do |input|
  trace = [] of String
  parser = TrackingParser.new(trace, "p")
  lexer = ParserLexer.new(input, trace, "L")
  status = parser.parse(lexer)
  result = parser.result
  text = result.try { |value| "#{value.text}|#{value.tag}" }
  puts({input, status, text, parser.diagnostics.map(&.message), trace}.to_json)
end
trace = [] of String
parser = PredicateParser.new(trace, "q")
status = parser.parse(ParserLexer.new("b d", trace, "L"))
puts({"predicate", status, parser.result.try(&.text), parser.diagnostics.map(&.message), trace}.to_json)
