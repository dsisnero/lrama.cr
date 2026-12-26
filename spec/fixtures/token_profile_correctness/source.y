%{
#include <stdio.h>
#include <string.h>
#include <ctype.h>
static const char *input = "";
static const char *result = NULL;
static int yylex();
static void yyerror();
%}
%token A GT SHR OPEN SEMI KW ID NUM
%%
start: A GT { result = "gt"; }
     | x SHR { result = "shift"; }
     | OPEN GT GT { result = "pair"; }
     | ID SEMI { result = "id"; }
     | number { result = "default"; };
x: A;
number: NUM;
%%
static int yylex(YYSTYPE *value) {
  (void)value;
  while (isspace((unsigned char)*input)) input++;
  if (!*input) return 0;
  if (*input >= 'a' && *input <= 'z') {
    const char *start = input;
    while (*input >= 'a' && *input <= 'z') input++;
    size_t length = (size_t)(input - start);
    if (length == 1 && *start == 'a') return A;
    if (length == 2 && !strncmp(start, "if", 2)) return KW;
    return ID;
  }
  if (isdigit((unsigned char)*input)) {
    while (isdigit((unsigned char)*input)) input++;
    return NUM;
  }
  switch (*input++) {
    case '>': if (*input == '>') { input++; return SHR; } return GT;
    case '<': return OPEN;
    case ';': return SEMI;
    default: return YYUNDEF;
  }
}
static void yyerror(YYLTYPE *location, const char *message) {
  (void)location;
  (void)message;
}
int main(void) {
  const char *inputs[] = {"a>", "a>>", "a>>>", "<>>", "word;", "if;", "123", " a \t >> "};
  for (int index = 0; index < 8; index++) {
    input = inputs[index];
    result = NULL;
    int status = yyparse();
    printf("[%d,%d,", index, status);
    if (status == 0 && result) printf("\"%s\"", result);
    else printf("null");
    puts("]");
  }
  return 0;
}
