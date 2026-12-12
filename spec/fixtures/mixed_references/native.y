%{
require "../../src/lrama/runtime"
%}
%token NUM
%lexer {
  token NUM /[0-9]+/ int
}
%%
start[result]: NUM[left] {
  $result = $1.as(Int32) + $left.as(Int32);
  puts "value=#{$result}"
};
%%
puts "status=#{Parser.new.parse(ParserLexer.new("7"))}"
