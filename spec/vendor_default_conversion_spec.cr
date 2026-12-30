require "./spec_helper"

private def vendor_default_grammar(source : String)
  file = Lrama::Lexer::GrammarFile.new("default.y", source)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
  grammar.prepare
  grammar.validate!
  grammar
end

describe "Latest-vendor parameterized defaults and conversion" do
  it "zero initializes an empty typed ordinary instance" do
    grammar = vendor_default_grammar("%token <Int32> A\n%rule absent(X) <Int32>: %empty;\n%%\nstart: absent(A) A;\n")
    rule = grammar.rules.find { |value| value.lhs.try(&.name) == "absent_A" } || raise "Missing instance"
    code = rule.token_code
    code.should_not be_nil
    code.to_s.should contain("static YYSTYPE yyzero")
  end

  it "emits a native numeric conversion for an explicitly retagged forward" do
    grammar = vendor_default_grammar("%union { int Int32; double Float64; }\n%token <Int32> A\n%rule %inline pass(X): X { $$ = $1; };\n%%\nstart: pass(A)[v]<Float64> { consume($v); } A;\n")
    states = Lrama::States.new(grammar)
    states.compute
    output = IO::Memory.new
    Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, "DefaultParser").render(output)
    output.to_s.should contain(".to_f64")
  end
  it "converts an ordinary forwarded value to its explicit instance type" do
    grammar = vendor_default_grammar("%union { int Int32; double Float64; }\n%token <Int32> A\n%rule pass(X): X { $$ = $1; };\n%%\nstart: pass(A)<Float64>;\n")
    states = Lrama::States.new(grammar)
    states.compute
    output = IO::Memory.new
    Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, "DefaultParser").render(output)
    output.to_s.should contain(".to_f64")
  end
  it "leaves an untyped union instance without a fabricated member or zero action" do
    grammar = vendor_default_grammar("%union { int i; }\n%token A\n%rule absent(X): %empty;\n%%\nstart: absent(A) A;\n")
    rule = grammar.rules.find { |value| value.lhs.try(&.name) == "absent_A" } || raise "Missing instance"
    rule.token_code.should be_nil
    rule.lhs.try(&.tag).should be_nil
  end

  it "preserves an explicit empty action instead of silently zeroing it" do
    grammar = vendor_default_grammar("%token A\n%rule absent(X) <Int32>: %empty { };\n%%\nstart: absent(A) A;\n")
    rule = grammar.rules.find { |value| value.lhs.try(&.name) == "absent_A" } || raise "Missing instance"
    rule.token_code.try(&.s_value.strip).should eq("")
  end

  it "leaves ordinary user productions on their maintained default contract" do
    grammar = vendor_default_grammar("%token A\n%%\nstart: absent A;\nabsent: %empty;\n")
    grammar.rules.last.token_code.should be_nil
  end

  it "reports an unqualified conversion instead of merely relabeling a value" do
    grammar = vendor_default_grammar("%union { int Int32; bool Bool; }\n%token <Int32> A\n%rule %inline pass(X): X { $$ = $1; };\n%%\nstart: pass(A)[v]<Bool> { consume($v); } A;\n")
    states = Lrama::States.new(grammar)
    states.compute
    expect_raises(Exception, "Native forwarding conversion to Bool is not qualified") do
      Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, "DefaultParser").render(IO::Memory.new)
    end
  end
  it "reports an unqualified ordinary primitive conversion before execution" do
    grammar = vendor_default_grammar("%union { int Int32; bool Bool; }\n%token <Int32> A\n%rule pass(X): X { $$ = $1; };\n%%\nstart: pass(A)<Bool>;\n")
    states = Lrama::States.new(grammar)
    states.compute
    expect_raises(Exception, "Native forwarding conversion to Bool is not qualified") do
      Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, "DefaultParser").render(IO::Memory.new)
    end
  end
  {"", "%inline "}.each do |inline|
    it "rejects a nonnumeric source in a #{inline.empty? ? "ordinary" : "inline"} numeric forward" do
      grammar = vendor_default_grammar("%union { int Int32; char *String; }\n%token <String> A\n%rule #{inline}pass(X): X { $$ = $1; };\n%%\nstart: pass(A)<Int32>;\n")
      states = Lrama::States.new(grammar)
      states.compute
      expect_raises(Exception, "Native forwarding conversion from String to Int32 is not qualified") do
        Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, "DefaultParser").render(IO::Memory.new)
      end
    end
  end
end
