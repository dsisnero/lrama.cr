require "./spec_helper"

private def vendor_instance_grammar(source : String)
  file = Lrama::Lexer::GrammarFile.new("instance.y", source)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
  grammar.prepare
  grammar.validate!
  grammar
end

describe "Latest-vendor parameterized instance identity" do
  { {"i", "d"}, {"d", "i"} }.each do |first, second|
    it "rejects <#{second}> after <#{first}> for the same call expression" do
      error = expect_raises(ParseError, "Conflicting tag <#{second}> for parameterized rule instance `wrap(A)`") do
        vendor_instance_grammar("%union { int i; double d; }\n%token A B C\n%rule wrap(X): X;\n%%\nstart: wrap(A)<#{first}> B | C wrap(A)<#{second}>;\n")
      end
      error.message.to_s.should contain("previous instantiation has tag <#{first}>")
    end
  end

  it "rejects an explicit tag conflicting with the generated name's declared type" do
    error = expect_raises(ParseError, "Conflicting tag <d> for parameterized rule instance `wrap(A)`") do
      vendor_instance_grammar("%union { int i; double d; }\n%token A\n%type <i> wrap_A\n%rule wrap(X): X;\n%%\nstart: wrap(A)<d>;\n")
    end
    error.message.to_s.should contain("`wrap_A` declared with tag <i>")
  end

  { {"<i> ", "has tag <i>"}, {"", "has no tag"} }.each do |token_tag, previous|
    it "rejects an incompatible nested call when the first instance #{previous}" do
      error = expect_raises(ParseError, "Conflicting tag <d> for parameterized rule instance `wrap(A)`") do
        vendor_instance_grammar("%union { int i; double d; }\n%token #{token_tag}A\n%rule wrap(X): X { $$ = $1; };\n%rule outer(X): wrap(X)<d> ';';\n%%\nstart: wrap(A) | '-' outer(A);\n")
      end
      error.message.to_s.should contain("previous instantiation #{previous}")
    end
  end

  it "reuses one explicitly tagged instance for equal tags and untagged recursion" do
    grammar = vendor_instance_grammar("%union { int i; }\n%token A\n%rule many(X): %empty | many(X) X;\n%%\nstart: many(A)<i> '+' | '-' many(A)<i>;\n")
    rules = grammar.rules.select { |rule| rule.lhs.try(&.name) == "many_A" }
    rules.map(&.rhs!.map(&.name)).should eq([[] of String, ["many_A", "A"]])
    rules.all? { |rule| rule.lhs.try(&.tag.try(&.member)) == "i" }.should be_true
  end

  it "skips both terminal and ordinary nonterminal names during instance allocation" do
    grammar = vendor_instance_grammar("%token A wrap_A\n%rule wrap(X): X;\n%%\nstart: wrap(A) wrap_A wrap_A_2;\nwrap_A_2: A;\n")
    grammar.rules.find { |rule| rule.lhs.try(&.name) == "start" }.try(&.rhs!.map(&.name)).should eq(["wrap_A_3", "wrap_A", "wrap_A_2"])
    grammar.rules.find { |rule| rule.lhs.try(&.name) == "wrap_A_3" }.try(&.rhs!.map(&.name)).should eq(["A"])
  end

  it "separates calls whose flattened generated names coincide" do
    grammar = vendor_instance_grammar("%token A B A_B\n%rule wrap(X): X;\n%rule wrap(X,Y): X Y;\n%%\nstart: wrap(A_B) wrap(A,B) wrap(A_B) wrap(A,B);\n")
    grammar.rules.last.rhs!.map(&.name).should eq(["wrap_A_B", "wrap_A_B_2", "wrap_A_B", "wrap_A_B_2"])
    grammar.rules.find { |rule| rule.lhs.try(&.name) == "wrap_A_B" }.try(&.rhs!.map(&.name)).should eq(["A_B"])
    grammar.rules.find { |rule| rule.lhs.try(&.name) == "wrap_A_B_2" }.try(&.rhs!.map(&.name)).should eq(["A", "B"])
  end
  it "retains the old rule tag projection while checking the effective declared instance type" do
    grammar = vendor_instance_grammar("%union { int i; double d; }\n%token <i> A\n%type <i> wrap_A\n%rule wrap(X) <d>: X { $$ = $1; };\n%%\nstart: wrap(A) wrap(A)<i>;\n")
    rule = grammar.rules.find { |value| value.lhs.try(&.name) == "wrap_A" } || raise "Missing instance"
    rule.lhs_tag.try(&.member).should eq("d")
    rule.lhs.try(&.tag.try(&.member)).should eq("i")
    grammar.parameterized_resolver.instantiations.size.should eq(1)
  end
end
