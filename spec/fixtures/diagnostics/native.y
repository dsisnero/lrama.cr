%{
require "../../src/lrama/runtime"
%}
%require "3.0"
%token wrap NUM
%token NUM
%left UNUSED
%rule wrap(X): X { $$ = $1; };
%rule wrap(Y): Y { $$ = $1; };
%lexer {
  token NUM /[0-9]+/ int
}
%%
start[result]: wrap(NUM) {
  $result = $1.as(Int32) * 2;
  puts "value=#{$result}"
} | {
  $result = 0;
  puts "value=#{$result}"
};
%%
puts "empty-status=#{Parser.new.parse(ParserLexer.new(""))}"
puts "number-status=#{Parser.new.parse(ParserLexer.new("7"))}"
