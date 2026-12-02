%{
require "../../src/lrama/runtime"
%}
%token NUM
%lexer {
  token NUM /[0-9]+/ int
}
%%
start: NUM { puts "action=#{$1.as(Int32)}"; $$ = $1; };
%%
parser = Parser.new(false)
lexer = ParserLexer.new("7")
puts "status=#{parser.parse(lexer)}"
