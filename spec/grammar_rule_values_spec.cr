require "json"
require "./spec_helper"
require "./support/rule_values"

describe Lrama::Grammar::Rule do
  fixture = JSON.parse(File.read("spec/fixtures/rule_values/cases.json"))
  fixture["equality"].as_a.each do |entry|
    it "compares semantic fields: #{entry["name"].as_s}" do
      RuleValueCases.equality(entry["name"].as_s).should eq(entry["equal"].as_bool)
    end
  end
  fixture["display"].as_a.each do |entry|
    it "preserves display/comment distinctions: #{entry["name"].as_s}" do
      JSON.parse(RuleValueCases.display(entry["name"].as_s).to_json).should eq(entry["expected"])
    end
  end

  it "uses equal value tokens in hash collections" do
    left = RuleValueCases.rule
    left.token_code = Lrama::Lexer::Token::UserCode.new("1", RuleValueCases.site)
    right = left.dup
    right.token_code = Lrama::Lexer::Token::UserCode.new("1", RuleValueCases.site)
    left.lhs_tag = Lrama::Lexer::Token::Tag.new("<int>", RuleValueCases.site)
    right.lhs_tag = Lrama::Lexer::Token::Tag.new("<int>", RuleValueCases.site)
    right.id = 99
    right._lhs_location = RuleValueCases.site
    right.original_rule = right
    left.hash.should eq(right.hash)
    Set{left, right}.size.should eq(1)
    {left => "value"}[right]?.should eq("value")
  end

  it "keeps state item identity based on rule IDs" do
    left = RuleValueCases.rule
    right = left.dup
    left.id = 1
    right.id = 2
    left.should eq(right)
    Lrama::State::Item.new(left, 0).should_not eq(Lrama::State::Item.new(right, 0))
  end

  it "keeps explicitly supplied empty arrays independent and usable before resolution" do
    left = Lrama::Grammar::Rule.new(rhs: [] of Lrama::Grammar::Symbol, _rhs: [] of Lrama::Grammar::Symbol::Id)
    right = Lrama::Grammar::Rule.new(rhs: [] of Lrama::Grammar::Symbol, _rhs: [] of Lrama::Grammar::Symbol::Id)
    left.rhs!.should be_empty
    left._rhs!.should be_empty
    left.rhs! << RuleValueCases.symbol("NUM", true)
    right.rhs!.should be_empty
    left._rhs! << Lrama::Grammar::Symbol::Id.new(name: "NUM", kind: :ident)
    right._rhs!.should be_empty
    right.display_name.should eq(" -> ε")
    right.as_comment.should eq(": %empty")
  end

  it "traces empty and midrule productions with epsilon" do
    text = "%token NUM\n%%\nexpr: %empty | NUM { 1; } NUM;\n%%\n"
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("rule.y", text))).parse
    grammar.prepare
    output = IO::Memory.new
    Lrama::Tracer.new(output, {:rules => true, :actions => true}).trace(grammar)
    output.to_s.should contain("expr -> ε\n")
    output.to_s.should contain("$@1 -> ε\n")
    grammar.rules.find { |value| value.lhs.try(&.name) == "expr" && value.empty_rule? }.try(&.as_comment).should eq("expr: %empty")
  end
end
