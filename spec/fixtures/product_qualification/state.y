%{
require "@RUNTIME@"
struct C6State
  getter text : String
  getter? recovered : Bool

  def initialize(@text, @recovered)
  end
end

def c6_state_shift(events : Array(String))
  events << "shift"
end

def c6_state_error(events : Array(String))
  events << "error"
end
%}
%define lr.type @LR_TYPE@
%parse-param {events : Array(String)}
%after-shift c6_state_shift
%after-shift-error-token c6_state_error
%token OPEN CLOSE BAD
%token TEXT : String
%type start : C6State
%lexer {
  state STRING
  token OPEN /"/ string in:INITIAL
  token TEXT /[a-z ]+/ string in:STRING
  token CLOSE /"/ string in:STRING
  token BAD "?" in:STRING
}
%%
start: OPEN TEXT CLOSE { events << "valid"; $$ = C6State.new($2, false); }
 | OPEN error CLOSE { events << "recovered"; $$ = C6State.new("recovered", true); };
%%
