require "./spec_helper"

private def vendor_forward_grammar(source : String)
  file = Lrama::Lexer::GrammarFile.new("forward.y", source)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
  grammar.prepare
  grammar.validate!
  grammar
end

describe "Latest-vendor pure inline forwarding" do
  it "forwards an alias into a midrule without saving a duplicate value" do
    grammar = vendor_forward_grammar("%union { int i; }\n%token <i> A\n%rule %inline pass(X): X { $$ = $1; };\n%%\nstart: pass(A)[v] { consume($v); } A;\n")
    grammar.rules.last.rhs!.map(&.name).should eq(["A", "$@1", "A"])
    grammar.rules[1].translated_code(grammar).to_s.should contain("consume((yyvsp[0].i))")
  end

  it "uses the actual forwarded position of a sequence" do
    grammar = vendor_forward_grammar("%union { int i; }\n%token <i> A B\n%rule %inline second(X,Y): X Y { $$ = $Y; };\n%%\nstart: second(A,B)[v] { consume($v); } A;\n")
    grammar.rules.last.rhs!.map(&.name).should eq(["A", "B", "$@1", "A"])
    grammar.rules[1].translated_code(grammar).to_s.should contain("consume((yyvsp[0].i))")
  end

  it "composes nested forwarding and a caller's default value" do
    grammar = vendor_forward_grammar("%union { int i; }\n%token <i> A B\n%rule %inline pass(X): X { $$ = $1; };\n%rule %inline second(X,Y): X Y { $$ = $2; };\n%%\nstart: pass(second(A,B));\n")
    grammar.rules.last.rhs!.map(&.name).should eq(["A", "B"])
    grammar.rules.last.translated_code(grammar).to_s.should contain("yyval = (yyvsp[1 + (0 - 1)])")
    grammar.rules.last.translated_code(grammar).to_s.should_not contain("yyinline_1.i =")
  end

  it "retains a conversion and its saved value for a different explicit tag" do
    grammar = vendor_forward_grammar("%union { int i; double d; }\n%token <i> A\n%rule %inline pass(X): X { $$ = $1; };\n%%\nstart: pass(A)[v]<d> { consume($v); } A;\n")
    grammar.rules.last.rhs!.map(&.name).should eq(["A", "@1", "$@2", "A"])
    grammar.rules[1].translated_code(grammar).to_s.should contain("(yyval.d) = (yyvsp[0].i)")
    grammar.rules[2].translated_code(grammar).to_s.should contain("consume((yyvsp[0].d))")
  end

  it "retains side effects and their saved semantic value" do
    grammar = vendor_forward_grammar("%union { int i; }\n%token <i> A\n%rule %inline pass(X) <i>: X { tick(); $$ = $1; };\n%%\nstart: pass(A)[v] { consume($v); } A;\n")
    grammar.rules.last.rhs!.map(&.name).should eq(["A", "@1", "$@2", "A"])
    grammar.rules[1].translated_code(grammar).to_s.should contain("tick();")
  end
end
