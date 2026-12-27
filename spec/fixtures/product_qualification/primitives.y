%{
require "@RUNTIME@"
struct C6Value
  getter integer : Int32
  getter number : Float64
  getter word : String
  getter bytes : Bytes

  def initialize(@integer, @number, @word, @bytes)
  end
end
%}
%define lr.type @LR_TYPE@
%define lexer.error_token true
%locations
%token I : Int32
%token F : Float64
%token S : String
%token ID : String
%token B : Bytes
%type start : C6Value
%lexer {
  skip /[ \t\r\n]+/
  token I /[0-9]+/ int
  token F /[0-9]+\.[0-9]+/ float
  token S "é" string
  token ID "word" symbol
  token B "xy" slice
}
%%
start: I F S ID B { $$ = C6Value.new($1, $2, $3 + $4, $5); };
%%
