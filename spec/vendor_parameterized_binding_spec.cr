require "./spec_helper"

private def vendor_binding_grammar(source : String)
  file = Lrama::Lexer::GrammarFile.new("vendor_binding.y", source)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
  grammar.prepare
  grammar.validate!
  grammar
end

describe "Latest-vendor parameterized binding" do
  it "selects inline rules by name and arity while leaving a bare terminal intact" do
    grammar = vendor_binding_grammar("%token helper A B\n%rule %inline helper(X): X;\n%rule %inline helper(X,Y): Y X;\n%%\nstart: helper helper(A) helper(A,B);\n")
    grammar.rules.last.rhs!.map(&.name).should eq(["helper", "A", "B", "A"])
  end

  it "lets a later ordinary definition shadow the same inline arity" do
    grammar = vendor_binding_grammar("%token A B\n%rule %inline helper(X): X;\n%rule helper(X): B X;\n%%\nstart: helper(A);\n")
    grammar.rules.last.rhs!.map(&.name).should eq(["helper_A"])
    grammar.rules.find { |rule| rule.lhs.try(&.name) == "helper_A" }.try(&.rhs!.map(&.name)).should eq(["B", "A"])
  end

  it "lets a later inline definition shadow the same ordinary arity" do
    grammar = vendor_binding_grammar("%token A B\n%rule helper(X): B X;\n%rule %inline helper(X): X;\n%%\nstart: helper(A);\n")
    grammar.rules.last.rhs!.map(&.name).should eq(["A"])
  end

  it "infers a common tag from the value forwarded by an ordinary instance" do
    grammar = vendor_binding_grammar("%union { int i; }\n%token <i> A B\n%rule pick(X,Y): X Y { $$ = $Y; };\n%%\nstart: pick(A,B) { take($1); };\n")
    rule = grammar.rules.find { |value| value.lhs.try(&.name) == "pick_A_B" } || raise "Missing pick instance"
    rule.lhs.try(&.tag.try(&.member)).should eq("i")
    rule.translated_code(grammar).should eq(" (yyval.i) = (yyvsp[0].i); ")
  end

  it "resolves named parameters before equal arguments erase their distinction" do
    grammar = vendor_binding_grammar("%token A\n%rule pair(X,Y): X Y { $$ = $X - $Y; };\n%%\nstart: pair(A,A);\n")
    rule = grammar.rules.find { |value| value.lhs.try(&.name) == "pair_A_A" } || raise "Missing pair instance"
    rule.translated_code(grammar).should eq(" (yyval) = (yyvsp[-1]) - (yyvsp[0]); ")
  end

  it "applies a parameter naming a rule inside inline and ordinary templates" do
    grammar = vendor_binding_grammar("%token A B\n%rule %inline twice(X): X X;\n%rule %inline apply_inline(F,X): F(X);\n%rule apply(F,X): B F(X);\n%%\nstart: apply(twice,A) apply_inline(twice,B);\n")
    grammar.rules.last.rhs!.map(&.name).should eq(["apply_twice_A", "B", "B"])
    rule = grammar.rules.find { |value| value.lhs.try(&.name) == "apply_twice_A" } || raise "Missing apply instance"
    rule.rhs!.map(&.name).should eq(["B", "A", "A"])
  end

  it "does not invent a common tag for differently typed alternatives" do
    grammar = vendor_binding_grammar("%union { int i; double d; }\n%token <i> A\n%token <d> B\n%rule choose(X,Y): X { $$ = $1; } | Y { $$ = $1; };\n%%\nstart: choose(A,B);\n")
    rules = grammar.rules.select { |rule| rule.lhs.try(&.name) == "choose_A_B" }
    rules.size.should eq(2)
    rules.all? { |rule| rule.lhs.try(&.tag).nil? }.should be_true
    rules.all?(&.token_code.nil?).should be_true
  end

  it "does not infer a forwarding tag from an action with side effects" do
    grammar = vendor_binding_grammar("%union { int i; }\n%token <i> A\n%rule compute(X): X { bump(); $$ = $1; };\n%%\nstart: compute(A);\n")
    rule = grammar.rules.find { |value| value.lhs.try(&.name) == "compute_A" } || raise "Missing compute instance"
    rule.lhs.try(&.tag).should be_nil
    expect_raises(Exception, "Tag is not specified") { rule.translated_code(grammar) }
  end

  it "rejects a cycle revealed by a rule-valued argument" do
    expect_raises(Exception, "Recursive inline definition detected: apply(apply, A)") do
      vendor_binding_grammar("%token A\n%rule %inline apply(F,X): F(F,X);\n%%\nstart: apply(apply,A);\n")
    end
  end

  it "rejects an argument that cannot be called as a rule" do
    expect_raises(Exception, "The argument for 'F' must be the name of a parameterized rule") do
      vendor_binding_grammar("%token A\n%rule apply(F): F(A);\n%%\nstart: apply(A);\n")
    end
  end

  it "reports the accepted arities of a called rule argument" do
    expect_raises(Exception, "The argument for 'F' is called with 1 argument. `pair` takes 2 arguments, but 1 is given") do
      vendor_binding_grammar("%token A\n%rule pair(X,Y): X Y;\n%rule %inline apply(F,X): F(X);\n%%\nstart: apply(pair,A);\n")
    end
  end

  it "forwards an untagged whole value without inventing a union member" do
    grammar = vendor_binding_grammar("%union { int i; }\n%token A B\n%rule pick(X,Y): X Y { $$ = $2; };\n%%\nstart: pick(A,B);\n")
    rule = grammar.rules.find { |value| value.lhs.try(&.name) == "pick_A_B" } || raise "Missing pick instance"
    rule.lhs.try(&.tag).should be_nil
    rule.translated_code(grammar).should eq(" yyval = (yyvsp[1 + (0 - 1)]); ")
  end

  it "does not apply a template's bindings to its caller's instance name" do
    grammar = vendor_binding_grammar("%token X Y\n%rule swap(X,Y): Y X;\n%%\nstart: swap(Y,X);\n")
    grammar.rules.last.rhs!.map(&.name).should eq(["swap_Y_X"])
    rule = grammar.rules.find { |value| value.lhs.try(&.name) == "swap_Y_X" } || raise "Missing swap instance"
    rule.rhs!.map(&.name).should eq(["X", "Y"])
  end

  it "keeps a callable rule name when the parameter stands for a symbol" do
    grammar = vendor_binding_grammar("%token A B\n%rule list(X): %empty | list(X) X;\n%rule %inline block(list): B list(list);\n%%\nstart: block(A);\n")
    grammar.rules.last.rhs!.map(&.name).should eq(["B", "list_A"])
  end

  it "prefers a passed rule over a rule named like the parameter" do
    grammar = vendor_binding_grammar("%token A B\n%rule wrap(X): B X;\n%rule twice(X): X X;\n%rule %inline apply(wrap,X): wrap(X);\n%%\nstart: apply(twice,A);\n")
    grammar.rules.last.rhs!.map(&.name).should eq(["twice_A"])
    rule = grammar.rules.find { |value| value.lhs.try(&.name) == "twice_A" } || raise "Missing twice instance"
    rule.rhs!.map(&.name).should eq(["A", "A"])
  end
end
