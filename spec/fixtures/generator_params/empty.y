%{
require "../../src/lrama/runtime"
%}
%param {factor : Int32} {   }
%param {}
%token NUM
%lexer {
  token NUM /[0-9]+/ int
}
%%
start: NUM { puts "action=#{factor * $1.as(Int32)}"; $$ = $1; };
%%
parser = Parser.new(5, false)
lexer = ParserLexer.new("7", 5)
puts "params=#{[parser.factor, lexer.factor].inspect}"
puts "status=#{parser.parse(lexer)}"
