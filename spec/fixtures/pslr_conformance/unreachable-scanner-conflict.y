//! requirements: RES-04
%token-pattern X /x/
%token-pattern T /t/
%token-pattern A /a/
%token-pattern B /a/
%left T
%%
s: n T | X T suffix;
n: X %prec T;
suffix: A | B;
