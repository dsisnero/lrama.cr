%{
def auxiliary_value : Int32
  1
end
%}
%token NUM
%lexer {
 token NUM /[0-9]/ int
}
%%
start: NUM { puts "value=#{auxiliary_value}"; };
%%
puts "stale epilogue"
