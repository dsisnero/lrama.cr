//! requirements: ACC-02 LR-08
%token-pattern A /ba/
%token-pattern B /a/
%left A
%left B
%%
s: n0 B;
n0: %prec A | B;
