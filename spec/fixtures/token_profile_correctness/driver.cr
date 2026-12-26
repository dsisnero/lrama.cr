require "./parser"
require "json"

class RecordingProfileLexer
  include Lrama::Runtime::Lexer
  getter calls = 0
  getter delivered = [] of Tuple(String, String?)

  def initialize(input : String, @plain : Bool)
    @lexer = ParserLexer.new(input)
  end

  def next_token : Lrama::Runtime::Token
    record(@lexer.next_token)
  end

  def next_token_for(profile : Lrama::Runtime::TokenProfile) : Lrama::Runtime::Token
    @calls += 1
    record(@plain ? @lexer.next_token : @lexer.next_token_for(profile))
  end

  private def record(token : Lrama::Runtime::Token)
    delivered << {symbol_name(token.sym), token.value.as(String?)}
    token
  end
end

def symbol_name(symbol : Int32) : String
  case symbol
  when Parser::YYEOF         then "EOF"
  when Parser::YYSYMBOL_A    then "A"
  when Parser::YYSYMBOL_GT   then "GT"
  when Parser::YYSYMBOL_SHR  then "SHR"
  when Parser::YYSYMBOL_OPEN then "OPEN"
  when Parser::YYSYMBOL_SEMI then "SEMI"
  when Parser::YYSYMBOL_KW   then "KW"
  when Parser::YYSYMBOL_ID   then "ID"
  when Parser::YYSYMBOL_NUM  then "NUM"
  else                            raise "Unexpected symbol #{symbol}"
  end
end

inputs = ["a>", "a>>", "a>>>", "<>>", "word;", "if;", "123", " a \t >> "]
inputs.each do |input|
  [false, true].each do |plain|
    parser = Parser.new
    lexer = RecordingProfileLexer.new(input, plain)
    status = parser.parse(lexer)
    puts({input, plain ? "plain" : "generated", status, parser.result.as(String?), lexer.calls, lexer.delivered}.to_json)
  end
end
