%{
require "@RUNTIME@"
%}
%define lr.type @LR_TYPE@
%token A B X Y BAD
@ON_ERROR@
%%
start: a X | b X Y;
a: A;
b: A | B B;
