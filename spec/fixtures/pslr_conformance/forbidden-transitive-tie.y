//! requirements: TIE-06
%token-pattern A /a/
%token-pattern B /b/
%token-pattern C /c/
%lex-tie A B
%lex-tie B C
%lex-no-tie A C
%%
s: A | B | C;
