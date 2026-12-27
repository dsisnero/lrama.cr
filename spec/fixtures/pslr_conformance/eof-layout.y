//! requirements: LAY-04 LAY-05 ACT-01 ACT-02
%token-pattern A /a+/
%token-pattern YYLAYOUT_SPACE / +/
%token-pattern YYLAYOUT_TAB /\t+/
%%
s: A;
