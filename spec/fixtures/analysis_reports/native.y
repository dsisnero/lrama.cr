%{
require "../../src/lrama/runtime"
%}
%token A B C D E
%lexer {
 token A "a"
 token B "b"
 token C "c"
 token D "d"
 token E "e"
}
%%
start: A first D | B first E | A second E | B second D;
first: C;
second: C;
%%
puts "states=#{Parser::YYPACT.size}"
parser = Parser.new
["acd", "bce", "ace", "bcd", "acc"].each do |input|
  puts "#{input}:#{parser.parse(ParserLexer.new(input))}"
end
