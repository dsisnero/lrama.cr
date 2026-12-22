%{
#include <stdio.h>
static const char *input = "";
static int yylex();
static void yyerror();
%}
%token A B C D E
%%
start: A first D | B first E | A second E | B second D;
first: C;
second: C;
%%
static int yylex(YYSTYPE *value) {
  (void)value;
  char c = *input++;
  switch (c) {
    case 'a': return A;
    case 'b': return B;
    case 'c': return C;
    case 'd': return D;
    case 'e': return E;
    case '\0': input--; return 0;
    default: return 0;
  }
}
static void yyerror(YYLTYPE *location, const char *message) {
  (void)location;
  (void)message;
}
int main(void) {
  const char *inputs[] = {"acd", "bce", "ace", "bcd", "acc"};
  for (int index = 0; index < 5; index++) {
    input = inputs[index];
    printf("%s:%d\n", inputs[index], yyparse());
  }
  return 0;
}
