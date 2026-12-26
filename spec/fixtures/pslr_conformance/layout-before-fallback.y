//! requirements: LAY-01 ERR-02
//! golden: "a a" => A A | error@2
%token-pattern A /a/
%token-pattern TEXT / +a/
%token-pattern YYLAYOUT / +/
%lex-prec YYLAYOUT << TEXT
%%
s: A;
