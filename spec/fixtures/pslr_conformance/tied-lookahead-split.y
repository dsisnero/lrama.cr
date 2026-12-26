//! requirements: LR-07
//! golden: "qxb" => Q X B | ok
%token-pattern P /p/
%token-pattern Q /q/
%token-pattern X /x/
%token-pattern Y /y/
%token-pattern A /a/
%token-pattern B /b/
%token-pattern C /b/
%lex-tie A C
%lex-prec B <- C
%%
s: P n A | Q n B;
n: X | X Y;
