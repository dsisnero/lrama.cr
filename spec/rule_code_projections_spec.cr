require "./spec_helper"

private def projection_grammar(text : String)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("projection.y", text))).parse
  grammar.prepare
  grammar
end

private class CustomRuleProjection < Lrama::Grammar::Rule
  def to_diagrams : Lrama::Diagram::Railroad::Sequence
    Lrama::Diagram::Railroad::Sequence.new([Lrama::Diagram::Railroad::Terminal.new("CUSTOM")] of Lrama::Diagram::Railroad::Node)
  end
end

describe "Public rule code projections" do
  it "returns nil for a prepared rule without an action" do
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("projection.y", "%%\nstart:;\n"))).parse
    grammar.prepare
    grammar.rules.last.translated_code(grammar).should be_nil
  end
  it "uses the default integer semantic type without a union" do
    grammar = projection_grammar("%token NUM\n%%\nstart: NUM { $$ = $1; };\n")
    grammar.rules.last.translated_code(grammar).should eq(" (yyval) = (yyvsp[0]); ")
  end

  it "does not infer a tag from the last RHS symbol for a zero index" do
    grammar = projection_grammar("%token <value> NUM\n%%\nstart: NUM { $0; };\n")
    grammar.rules.last.translated_code(grammar).should eq(" (yyvsp[-1]); ")
  end

  it "requires an explicit zero-index tag with a union" do
    grammar = projection_grammar("%union { int value; }\n%token <value> NUM\n%%\nstart: NUM { $0; };\n")
    expect_raises(Exception, "Tag is not specified for '$0' in 'start -> NUM'") do
      grammar.rules.last.translated_code(grammar)
    end
  end

  it "retains tagged reference, location and index projections" do
    grammar = projection_grammar("%union { int value; }\n%token <value> NUM\n%type <value> start\n%%\nstart: NUM { $$ = $1; @$ = @1; $:1; };\n")
    grammar.rules.last.translated_code(grammar).should eq(" (yyval.value) = (yyvsp[0].value); (yyloc) = (yylsp[0]); (0 - 1); ")
  end
  it "constructs the source grammar-aware action translator by keyword" do
    grammar = projection_grammar("%token NUM\n%%\nstart: NUM { $$ = $1; };\n")
    rule = grammar.rules.last
    code = rule.token_code || raise "Missing action"
    action = Lrama::Grammar::Code::RuleAction.new(type: :rule_action, token_code: code, rule: rule, grammar: grammar)
    action.translated_code.should eq(" (yyval) = (yyvsp[0]); ")
  end
  it "projects an empty RHS as a diagram skip" do
    grammar = projection_grammar("%%\nstart:;\n")
    projection = grammar.rules.last.to_diagrams
    projection.to_s.should eq("Skip()")
    projection.child_nodes.should be_empty
  end
  it "projects ordered terminal/nonterminal snapshots independently of later RHS replacement" do
    grammar = projection_grammar("%token NUM\n%%\nstart: NUM other;\nother:;\n")
    rule = grammar.rules.find { |item| item.lhs.try(&.name) == "start" } || raise "Missing start"
    projection = rule.to_diagrams
    projection.to_s.should eq("Sequence(Terminal(NUM, href=, title=, cls=), NonTerminal(other, href=, title=, cls=))")
    projection.child_nodes.map(&.to_s).should eq(["Terminal(NUM, href=, title=, cls=)", "NonTerminal(other, href=, title=, cls=)"])
    rule.rhs = [] of Lrama::Grammar::Symbol
    rule.to_diagrams.to_s.should eq("Skip()")
    projection.child_nodes.size.should eq(2)
    svg = projection.render("start")
    svg.should contain("class=\"terminal\"")
    svg.should contain("class=\"non-terminal\"")
    svg.should contain(">NUM</text>")
    svg.should contain(">other</text>")
  end

  it "observes later grammar union replacement through the action context" do
    grammar = projection_grammar("%union { int value; }\n%token NUM\n%%\nstart: NUM { $1; };\n")
    rule = grammar.rules.last
    code = rule.token_code || raise "Missing action"
    action = Lrama::Grammar::Code::RuleAction.new(type: :rule_action, token_code: code, rule: rule, grammar: grammar)
    expect_raises(Exception, "Tag is not specified for '$1' in 'start -> NUM'") { action.translated_code }
    grammar.union = nil
    action.translated_code.should eq(" (yyvsp[0]); ")
  end

  it "retains the strict native three-argument constructor" do
    grammar = projection_grammar("%token NUM\n%%\nstart: NUM { $$ = $1; };\n")
    rule = grammar.rules.last
    code = rule.token_code || raise "Missing action"
    action = Lrama::Grammar::Code::RuleAction.new(:rule_action, code, rule)
    expect_raises(Exception, "Tag is not specified for '$1' in 'start -> NUM'") { action.translated_code }
  end
  it "uses rule diagram projections in linked rendering while preserving the original RHS" do
    lhs = Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: "start", kind: :ident), term: false)
    rhs = Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: "NUM", kind: :ident), term: true)
    rule = CustomRuleProjection.new(lhs: lhs, rhs: [rhs])
    grammar = Lrama::Grammar.new
    grammar.rules = [rule] of Lrama::Grammar::Rule
    original = rule.rhs
    diagram = Lrama::Diagram.new(io: IO::Memory.new, grammar: grammar)
    diagram.linked_sections.first[:svg].should contain(">CUSTOM</text>")
    rule.rhs.should eq([rhs])
    rule.rhs.same?(original).should be_true
  end
end
