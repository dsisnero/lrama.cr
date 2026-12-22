#include <stdio.h>
@VALUE_TYPE@
typedef struct { int first_line, first_column, last_line, last_column; } Location;
int main(void) {
  Value values[16]; Location locations[16];
  for (int i = 0; i < 16; i++) {
    @INITIALIZE@
    locations[i] = (Location){1, 3, 1, 3};
  }
  Value *yyvsp = values + 8;
  Location *yylsp = locations + 8;
  Value yyval;
  @ZERO@
  Location yyloc = {1, 0, 1, 0};
  @ASSIGN@
  @ACTION@
  printf("@NAME@=%d\n", @RESULT@);
  return 0;
}
