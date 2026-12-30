%union {
  int i;
}
%token <i> tNUMBER
%type <i> program expr term factor
%%
program: expr;
expr: term
    | expr '+' term { $$ = $1 + $3; };
term: factor
    | term '*' factor { $$ = $1 * $3; };
factor: tNUMBER
      | '(' expr ')' { $$ = $2; };
%%
