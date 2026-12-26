//! requirements: LR-08
%token-pattern A /a/
%token-pattern B /b/
%%
s: n A | B n B;
n: A;
