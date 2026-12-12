%{
require "../../src/lrama/runtime"
%}
%token NUM
%lexer {
  token NUM /[0-9]+/ int
}
%%
start[result]: {
  $result = 7;
  puts "value=#{$result}"
};
%%
puts "status=#{Parser.new.parse(ParserLexer.new(""))}"
