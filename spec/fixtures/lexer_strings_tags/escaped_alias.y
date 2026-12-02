%{
require "../../src/lrama/runtime"
%}
%token QUOTE "\""
%%
start: "\"" { puts "quote=#{$1.as(String)}"; $$ = $1; };
%%
class AliasLexer
  include Lrama::Runtime::Lexer
  @done = false

  def next_token : Lrama::Runtime::Token
    return Lrama::Runtime::Token.new(Parser::YYEOF) if @done
    @done = true
    Lrama::Runtime::Token.new(Parser::YYSYMBOL_QUOTE, "\"")
  end
end
puts "status=#{Parser.new.parse(AliasLexer.new)}"
