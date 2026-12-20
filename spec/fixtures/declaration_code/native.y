%token <value> NUM
%token SEMI
%type <value> start
%printer { show($$); } NUM
%destructor { clean($$); } NUM
%error-token { $$ = 11; } NUM
%lexer {
 token NUM /[0-9]/ int
 token SEMI ";"
}
%%
start: NUM SEMI { puts "value=#{$1}"; };
