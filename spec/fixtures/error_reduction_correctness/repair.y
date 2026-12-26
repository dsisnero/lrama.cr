%{
require "@RUNTIME@"
%}
%define lr.type @LR_TYPE@
%token <String> A B C
%type <String> start
%error-token { $$ = "repaired"; } B
%lexer {
  skip /[ \t]+/
  token A "a" string
  token B "b" string
  token C "c" string
}
%%
start: A B C { $$ = $<String>1 + "|" + $<String>2 + "|" + $<String>3; };
%%
