%{
require "../../src/lrama/runtime"
%}
%token/* declared */NUM
%lexer{
  token NUM /[0-9]+/ int
}
%%
start /* rule */ [ /* before alias */ lhs /* after alias */ ] // before colon
 : NUM {
  puts "value=#{$1.as(Int32)}"
  $$ = $1;
};
%%
puts "status=#{Parser.new.parse(ParserLexer.new("7"))}"
