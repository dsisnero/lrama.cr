//! requirements: TIE-02 TIE-05
%token-pattern X /x/
%token-pattern A /a/
%token-pattern B /a/
%symbol-set left A
%symbol-set right B
%lex-no-tie A B
%lex-tie left right
%lex-prec A <- B
%%
s: X A | B;
