%{
#include <stdio.h>
int auxiliary_value(void) { return 1; }
%}
%locations
%code provides {
static int yylex(YYSTYPE *value, YYLTYPE *location);
static void yyerror(YYLTYPE *location, const char *message);
}
%token NUM
%%
start: NUM { printf("value=%d\n", auxiliary_value()); };
%%
int main(void) { puts("stale epilogue"); return 1; }
