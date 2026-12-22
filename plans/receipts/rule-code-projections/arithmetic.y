%{
require "../../src/lrama/runtime"
%}
%token NUM PLUS
%left PLUS
%lexer {
  token NUM /[0-9]+/ int
  token PLUS /\+/
  skip /[ \t\n]+/
}
%%
start: expr { $$ = $1; puts "result=" + $1.as(Int32).to_s; };
expr: NUM
    | expr PLUS expr { $$ = $1.as(Int32) + $3.as(Int32); }
    ;
%%
status = Parser.new.parse(ParserLexer.new("12 + 30"))
puts "status=#{status}"
raise "Parse failed" unless status == 0
