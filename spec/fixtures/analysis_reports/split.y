%{
// Prologue
%}

%define lr.type ielr

%token a
%token b
%token c

%%

S: S2
 ;

S2: a A1 a
  | a A2 b
  | b A1 b
  | b A2 a
  ;

A1: c
 ;

A2: c
 ;

%%
