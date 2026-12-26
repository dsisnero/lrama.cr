//! requirements: RES-06
%token-pattern X /x/
%token-pattern A /a/
%token-pattern B /aa/
%lex-prec A -~ B
%%
s: X A | B;
