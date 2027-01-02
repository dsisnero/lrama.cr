%token NONE
%precedence LOW
%precedence MID
%precedence HIGH
%left LEFT
%right RIGHT
%nonassoc NONASSOC
%%
start: plain | low | mid | high | left | right | nonassoc;
plain: %empty;
low: %empty %prec LOW;
mid: %empty %prec MID;
high: %empty %prec HIGH;
left: %empty %prec LEFT;
right: %empty %prec RIGHT;
nonassoc: %empty %prec NONASSOC;
