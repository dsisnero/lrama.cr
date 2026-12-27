%{
require "@RUNTIME@"
%}
%define lr.type @LR_TYPE@
%token A B X Y BAD
%lexer {
  token A /a/ string
  token B /b/ string
  token X /x/ string
  token Y /y/ string
  token BAD /bad/ string
}
@ON_ERROR@
%%
start: a X | b X Y;
a: A;
b: A | B B;
