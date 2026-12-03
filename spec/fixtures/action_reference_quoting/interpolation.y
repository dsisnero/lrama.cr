%{
require "../../src/lrama/runtime"
%}
%token NUM
%lexer {
  token NUM /[0-9]+/ int
}
%%
start: NUM {
  # This is plain comment text: $99 and @99.
  puts "literal $99 @99 $:99"
  puts "escaped=\#{literal $99}"
  puts "unicode=é#{$<Int32>1}"
  puts "nested=#{ {"key" => "#{$1.as(Int32) + 1}"}["key"] }"
  $$ = $1;
};
%%
puts "status=#{Parser.new.parse(ParserLexer.new("7"))}"
