%define native.require "../../src/lrama/runtime"
%token FALSE NIL
%type start : Bool?
%lexer {
  token FALSE "false"
  token NIL "nil"
}
%%
start: FALSE { $$ = false; } | NIL { $$ = nil; };
