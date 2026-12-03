%{
require "../../src/lrama/runtime"
# This native prologue comment contains %} and }.
%}
%token NUM
%lexer {
  token NUM /[0-9]+/ int
}
%%
start: NUM {
  # These braces are comment text: } {.
  puts "quote=\"} and {"
  puts "literal=/* } $99 */"
  puts "nested=#{ {"key" => "#{$1.as(Int32) + 1}"}["key"] }"
  puts "escaped=\#{literal $99 }"
  $$ = $1;
};
%%
puts "status=#{Parser.new.parse(ParserLexer.new("7"))}"
