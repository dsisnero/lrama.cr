%{
require "../../src/lrama/runtime"
%}
%define lr.type @LR_TYPE@
%token A GT SHR OPEN SEMI KW ID NUM
%lexer {
  skip /[ \t\r\n]+/
  token A "a" string
  token GT ">" string
  token SHR ">>" string
  token OPEN "<" string
  token SEMI ";" string
  token KW "if" string
  token ID /[a-z]+/ string
  token NUM /[0-9]+/ string
}
%%
start: A GT { $$ = "gt"; }
     | x SHR { $$ = "shift"; }
     | OPEN GT GT { $$ = "pair"; }
     | ID SEMI { $$ = "id"; }
     | number { $$ = "default"; };
x: A;
number: NUM;
