%{
require "../../src/lrama/runtime"
%}
%parse-param {factor : Int32} {bias : Int32}
%lex-param {prefix : String} {suffix : String}
%token NUM
%lexer {
  token NUM /[0-9]+/ int
}
%%
start: NUM { puts "action=#{factor * $1.as(Int32) + bias}"; $$ = $1; };
%%
parser = Parser.new(3, 4, false)
lexer = ParserLexer.new("7", "left", "right")
puts "parser=#{[parser.factor, parser.bias].inspect}"
puts "lexer=#{[lexer.prefix, lexer.suffix].inspect}"
puts "status=#{parser.parse(lexer)}"
