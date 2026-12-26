//! requirements: LR-01 ERR-05
%token-pattern A /a/
%token-pattern B /b/
%left A
%%
s: A n A | B n B;
n: A | A A;
