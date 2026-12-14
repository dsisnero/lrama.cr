%{
#include <stdio.h>
#include <stdlib.h>
static const char *input;
static int pos;
static void shift_error(int seed) { printf("error-shift=%d\n", seed); }
static void popper(int len, int seed) { printf("pop=%d:%d\n", len, seed); }
static void shift(int seed) { printf("shift=%d\n", seed); }
static void before(int len, int seed) { printf("before=%d:%d\n", len, seed); }
static void after(int len, int seed) { printf("after=%d:%d\n", len, seed); }
%}
%locations
%parse-param {int seed}
%union {int val;}
%token <val> NUM
%type <val> start
%token SEMI BAD
%initial-action { puts("initial"); }
%after-shift shift
%before-reduce before
%after-reduce after
%after-shift-error-token shift_error
%after-pop-stack popper
%code provides {
static int yylex(YYSTYPE *v, YYLTYPE *l);
static int yyerror(YYLTYPE *l, int seed, const char *s);
}
%%
start: NUM SEMI { printf("ok=%d\n", $1); } | error SEMI { puts("recovered"); };
%%
static int yylex(YYSTYPE *v, YYLTYPE *l) {
  int c = input[pos]; l->first_line=l->last_line=1;
  l->first_column=pos+1; l->last_column=pos+2;
  if (!c) return 0;
  pos++; if (c == ';') return SEMI; if (c == '?') return BAD; v->val = c - '0'; return NUM;
}
static int yyerror(YYLTYPE *l, int seed, const char *s) { puts("error"); return 0; }
int main(void) { input="2?;"; puts("recovery-hooks"); puts("input=\"2?;\""); printf("status=%d\n", yyparse(9)); puts("diagnostics=1"); return 0; }
