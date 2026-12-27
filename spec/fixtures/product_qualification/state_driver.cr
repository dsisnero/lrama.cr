require "./parser"
require "json"

actual_backend = {% if flag?(:use_logos_generated_lexer) %} "logos" {% else %} "default" {% end %}
raise "Wrong generated backend" unless ARGV.shift? == actual_backend

class StatefulLexer
  include ParserSemanticTypes::Lexer

  def initialize(input : String)
    @lexer = ParserLexer.new(input)
  end

  def next_token : ParserSemanticTypes::Token
    switch_state(@lexer.next_token)
  end

  def next_token_for(profile : Lrama::Runtime::TokenProfile) : ParserSemanticTypes::Token
    switch_state(@lexer.next_token_for(profile))
  end

  private def switch_state(token : ParserSemanticTypes::Token) : ParserSemanticTypes::Token
    case token.sym
    when Parser::YYSYMBOL_OPEN
      @lexer.begin(ParserLexer::STATE_STRING)
    when Parser::YYSYMBOL_CLOSE
      @lexer.begin(ParserLexer::STATE_INITIAL)
    end
    token
  end
end

["\"hello world\"", "\"?\""].each_with_index do |input, index|
  events = [] of String
  parser = Parser.new(events)
  status = parser.parse(StatefulLexer.new(input))
  raise "Stateful input rejected" unless status == 0
  value = parser.result || raise "Missing accepted struct result"
  expected_text = index == 0 ? "hello world" : "recovered"
  expected_events = index == 0 ? ["shift", "shift", "shift", "valid", "shift"] : ["shift", "error", "error", "shift", "recovered", "shift"]
  expected_errors = index == 0 ? [] of String : ["syntax error, expected: TEXT"]
  raise "Stateful struct value changed" unless value.text == expected_text && value.recovered? == (index == 1)
  raise "Stateful action trace changed: #{events.inspect}" unless events == expected_events
  errors = parser.diagnostics.map(&.message)
  raise "Stateful recovery diagnostic changed" unless errors == expected_errors
  puts({input, status, value.text, value.recovered?, errors, events}.to_json)
end
