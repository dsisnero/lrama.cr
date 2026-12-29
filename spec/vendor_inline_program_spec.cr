require "./spec_helper"
require "json"

private def vendor_inline_grammar(source : String)
  file = Lrama::Lexer::GrammarFile.new("inline_execution.y", source)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
  grammar.prepare
  grammar.validate!
  grammar
end

describe "Structured inline actions" do
  it "accepts a declared tag on an inline definition" do
    grammar = vendor_inline_grammar("%token <i> NUM\n%rule %inline ticked(X) <i>: X { tick(); $$ = $1; };\n%%\nstart: ticked(NUM) { consume($1); };\n")
    grammar.parameterized_rules.first.tag.try(&.member).should eq("i")
    (grammar.rules.last.token_code || raise "Missing inline action").s_value.should contain("yyinline_1.i")
  end

  it "keeps a single saved result in the C projection and retains user source locations" do
    source = "%union { int i; }\n%token <i> NUM\n%rule %inline ticked(X): X { tick(); $$ = $1 + 10; };\n%%\nstart: ticked(NUM) <i> { consume($1, $1); };\n"
    grammar = vendor_inline_grammar(source)
    rule = grammar.rules.last
    code = rule.token_code.as(Lrama::Grammar::Inline::PlannedCode)
    translated = Lrama::Grammar::Code::RuleAction.new(:rule_action, code, rule, grammar).translated_code
    translated.scan("tick();").size.should eq(1)
    translated.should contain("consume((yyinline_1.i), (yyinline_1.i))")
    translated.should contain("yyinline_1 = (yyvsp[1 + (0 - 1)])")
    code.location.try(&.first_line).should eq(5)
    grammar.parameterized_rules.first.rhs.first.action.try(&.code.s_value).should eq(" tick(); $$ = $1 + 10; ")
  end

  it "preserves Unicode comments and skips apparent references inside strings" do
    source = "%token NUM\n%rule %inline ticked(X): X { /* é中 $2 */ log(\"$8\"); $$ = $1; };\n%%\nstart: ticked(NUM) { consume($1, $1); };\n"
    grammar = vendor_inline_grammar(source)
    code = grammar.rules.last.token_code.as(Lrama::Grammar::Inline::PlannedCode)
    code.s_value.should contain("/* é中 $2 */ log(\"$8\");")
    code.references.compact_map(&.index).should_not contain(8)
  end

  it "rejects following value references before lowering a planned action" do
    expect_raises(Exception, "Can not refer following component") do
      vendor_inline_grammar("%token NUM\n%rule %inline bad(X): X { $$ = $2; };\n%%\nstart: bad(NUM);\n")
    end
  end

  it "keeps union tag validation for saved inline values" do
    error = expect_raises(Exception, "Tag is not specified for inline rule 'ticked'") do
      vendor_inline_grammar("%union { int i; }\n%token <i> NUM\n%rule %inline ticked(X): X { tick(); $$ = $1 + 1; };\n%%\nstart: ticked(NUM) { consume($1); };\n")
    end
    (error.message || "").should contain("inline_execution.y:5:")
  end

  it "places saved reductions at the call while retaining the action's source span" do
    grammar = vendor_inline_grammar("%token <i> NUM\n%rule %inline ticked(X) <i>: X { tick(); $$ = $1; };\n%%\nstart: ticked(NUM)\n { seen($1); } NUM\n { consume($1, $3); };\n")
    saved = grammar.rules.find { |rule| rule.position_in_original_rule_rhs == 1 } || raise "Missing saved result"
    code = saved.token_code.as(Lrama::Grammar::Inline::PlannedCode)
    code.location.try(&.first_line).should eq(4)
    code.program.body.location.try(&.first_line).should eq(2)
  end

  JSON.parse(File.read(File.join(__DIR__, "fixtures", "vendor", "inline_execution.json"))).as_a.each do |entry|
    it "lowers #{entry["name"]} without leaving an inline nonterminal" do
      grammar = vendor_inline_grammar(entry["native"].as_s)
      grammar.rules.last.rhs!.all?(&.term?).should be_true
      grammar.rules.last.token_code.should be_a(Lrama::Grammar::Inline::PlannedCode)
      states = Lrama::States.new(grammar)
      states.compute
      output = IO::Memory.new
      Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, "InlineSpecParser").render(output)
      output.to_s.should_not contain("YYSTYPE")
      output.to_s.should_not contain("yyvsp")
      output.to_s.should contain("yyinline_")
    end
  end

  JSON.parse(File.read(File.join(__DIR__, "fixtures", "vendor", "inline_saved_execution.json"))).as_a.each do |entry|
    it "transports #{entry["name"]} through reductions without a free local" do
      grammar = vendor_inline_grammar(entry["native"].as_s)
      final = grammar.rules.last
      final.rhs!.any?(&.name.starts_with?("ticked")).should be_false
      expected = entry["name"].as_s == "nested-saved" ? 3 : (entry["name"].as_s == "deferred-effect" ? 1 : 2)
      final.rhs!.count(&.nterm?).should eq(expected)
      grammar.rules.select(&.position_in_original_rule_rhs).each do |rule|
        code = rule.token_code.as(Lrama::Grammar::Inline::PlannedCode)
        code.program.body.pieces.select(Lrama::Grammar::Inline::Operand).all? { |operand| operand.local.nil? }.should be_true
      end
    end
  end
end
