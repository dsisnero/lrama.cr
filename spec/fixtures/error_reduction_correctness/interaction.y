%{
require "@RUNTIME@"

class C2Value
  getter text : String
  getter tag : String

  def initialize(@text : String, @tag : String = "")
  end
end

def c2_after_shift(trace : Array(String), prefix : String)
  trace << "#{prefix}:after_shift"
end

def c2_before_reduce(length : Int32, trace : Array(String), prefix : String)
  trace << "#{prefix}:before_reduce:#{length}"
end

def c2_after_reduce(length : Int32, trace : Array(String), prefix : String)
  trace << "#{prefix}:after_reduce:#{length}"
end

def c2_after_shift_error_token(trace : Array(String), prefix : String)
  trace << "#{prefix}:error_shift"
end

def c2_after_pop_stack(length : Int32, trace : Array(String), prefix : String)
  trace << "#{prefix}:pop:#{length}"
end
%}
%define lr.type @LR_TYPE@
%param {trace : Array(String)}
%parse-param {prefix : String}
%lex-param {label : String}
%after-shift c2_after_shift
%before-reduce c2_before_reduce
%after-reduce c2_after_reduce
%after-shift-error-token c2_after_shift_error_token
%after-pop-stack c2_after_pop_stack
%token <String> A B C D
%token BAD
%type <String> x
%type <Bool> guard
%type <C2Value> start
%error-token { $$ = "repaired"; } B
%on_error_reduce x
%lexer {
  skip /[ \t]+/
  token A "a" string
  token B "b" string
  token C "c" string
  token D "d" string
  token BAD "x"
}
%%
start: x B {
         $$ = C2Value.new(prefix + ":" + $<String>1 + $<String>2, "seq")
         trace << "action:start:seq"
       }
     | x error C {
         $$ = C2Value.new(prefix + ":" + $<String>3, "recovered")
         trace << "action:start:recovered"
       }
     | A B {
         $$ = C2Value.new(prefix + ":" + $<String>1 + $<String>2, "ab")
         trace << "action:start:ab"
       }
     | guard D {
         $$ = C2Value.new(prefix + ":" + $<String>2, "guard")
         trace << "action:start:guard"
       };
x: A {
     $$ = $<String>1
     trace << "action:x"
   };
guard: B {
         $$ = false
         trace << "action:guard"
       };
%%
