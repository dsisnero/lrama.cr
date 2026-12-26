//! requirements: LR-03 LR-04
//! purpose: scanner context after the synthetic parser path D D D D; not a byte-input witness
%token-pattern A /ba/
%token-pattern D /[a-c]+/
%lex-prec D <~ A
%%
s: n0 A;
n0: D | n0 n0 n0;
