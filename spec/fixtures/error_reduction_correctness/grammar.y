%{
require "@RUNTIME@"
%}
%define lr.type @LR_TYPE@
%token A B C BAD
%lexer {
  skip /[ \t]+/
  token A "a" string
  token B "b" string
  token C "c" string
  token BAD "x" string
}
%on_error_reduce x
%%
start: x B { $$ = "b"; }
     | x error C { $$ = "c"; }
     | A B { $$ = "ab"; };
x: A { $$ = "x"; };
