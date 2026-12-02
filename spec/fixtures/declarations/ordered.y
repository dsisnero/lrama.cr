%require "3.0"
%{
prologue();
%}
%define feature first
%define feature last
%expect 0
%no-stdlib
%locations
%lex-param {int lex_a} {int lex_b}
%parse-param {int parse_a}
%param {int both}
%union { int i; int j; }
%code requires { code(); }
%initial-action { initial(); }
%printer { print(); } NUM <i>
%destructor { destroy(); } NUM <i>
%error-token { error_token(); } NUM <i>
%after-shift after_shift_cb
%before-reduce before_reduce_cb
%after-reduce after_reduce_cb
%after-shift-error-token shift_error_cb
%after-pop-stack pop_cb
%token <i> NUM 300 "number"
%type <i> expr
%nterm <i> expr
%left <i> '+' <j> '-'
%start expr
%rule option(X): %empty | X { $$ = $X; };
%rule zero(X): %empty;
%rule %inline pass: NUM;
%%
expr[result]: option(NUM) { $result = $1; };
%%
epilogue();
