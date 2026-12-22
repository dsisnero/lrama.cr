%{
require "../../src/lrama/runtime"

class AstNode
  getter text : String
  getter children : Array(AstNode)

  def initialize(@text : String, @children = [] of AstNode)
  end

  def dump : String
    children.empty? ? text : "(" + text + " " + children.map(&.dump).join(" ") + ")"
  end
end
%}
%token <Int32> NUM
%token PLUS
%type <AstNode> start expr
%left PLUS
%lexer {
  token NUM /[0-9]+/ int
  token PLUS /\+/
  skip /[ \t\n]+/
}
%%
start: expr { $$ = $<AstNode>1; puts $<AstNode>1.dump; };
expr: NUM { $$ = AstNode.new($<Int32>1.to_s); }
    | expr PLUS expr { $$ = AstNode.new("add", [$<AstNode>1, $<AstNode>3]); }
    ;
%%
status = Ast.new.parse(AstLexer.new("12 + 30"))
puts "status=#{status}"
raise "Parse failed" unless status == 0
