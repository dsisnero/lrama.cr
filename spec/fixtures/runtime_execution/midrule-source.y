%{
#include <stdio.h>
#include <stdlib.h>
static const char *input;
static int pos;
static void shift(int seed) { printf("shift=%d\n", seed); }
static void before(int len, int seed) { printf("before=%d:%d\n", len, seed); }
static void after(int len, int seed) { printf("after=%d:%d\n", len, seed); }
%}
%locations
%parse-param {int seed}
%union {int val;}
%token <val> NUM
%type <val> start
%initial-action { puts("initial"); }
%after-shift shift
%before-reduce before
%after-reduce after
%code provides {
static int yylex(YYSTYPE *v, YYLTYPE *l);
static int yyerror(YYLTYPE *l, int seed, const char *s);
}
%%
start: NUM { printf("mid=%d\n", $1); $<val>$ = $1 + 10; } NUM { printf("sum=%d\n", $1 + $<val>2 + $3); printf("loc=%d:%d\n", @1.first_column, @3.last_column); };
%%
static int yylex(YYSTYPE *v, YYLTYPE *l) {
  int c = input[pos]; l->first_line=l->last_line=1;
  l->first_column=pos+1; l->last_column=pos+2;
  if (!c) return 0;
  pos++; v->val = c - '0'; return NUM;
}
static int yyerror(YYLTYPE *l, int seed, const char *s) { puts("error"); return 0; }
int main(void) { input="24"; puts("midrule-hooks"); puts("input=\"24\""); printf("status=%d\n", yyparse(9)); puts("diagnostics=0"); return 0; }
