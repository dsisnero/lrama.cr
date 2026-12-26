//! requirements: TIE-01 TIE-03
%token-pattern X /x/
%token-pattern A /a/
%token-pattern M /m/
%token-pattern W /m/
%symbol-set group M
%lex-tie A group
%lex-tie A W
%lex-prec M <- W
%%
s: X M | A | W;
