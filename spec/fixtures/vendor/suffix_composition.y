%union { int i; }
%token <i> A
%rule block(X): '{' terminated(X, ';')* '}' ;
%%
program: preceded('=', A)?[value]<i> block(delimited('(', A, ')')+) { use($value); } ;
