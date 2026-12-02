%{
require "../../src/lrama/runtime"
%}
%parse-param {base : Int32}
%param {shared : Array(Int32)}
%lex-param {prefix : String} {suffix : String}
%parse-param {delta : Int32}
%token NUM
%lexer {
  token NUM /[0-9]+/ int
}
%%
start: NUM { shared << base + delta + $1.as(Int32); puts "action=#{shared.last}"; $$ = $1; };
%%
shared = [] of Int32
parser = Parser.new(10, shared, 5, false)
lexer = ParserLexer.new("7", shared, "left", "right")
puts "shared=#{parser.shared.same?(shared) && lexer.shared.same?(shared)}"
puts "parser=#{[parser.base, parser.delta].inspect}"
puts "lexer=#{[lexer.prefix, lexer.suffix].inspect}"
puts "status=#{parser.parse(lexer)}"
puts "values=#{shared.inspect}"
