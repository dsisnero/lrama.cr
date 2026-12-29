require "./spec_helper"

module VendorSuffixContract
  def self.signature(source : String)
    file = Lrama::Lexer::GrammarFile.new("suffix.y", source)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
    Lrama::Stdlib.merge_into(grammar)
    grammar.prepare
    grammar.validate!
    grammar.rules.map do |rule|
      lhs = rule.lhs || raise "Prepared rule is missing its LHS"
      {lhs.id.name, rule.rhs!.map(&.id.name), rule.translated_code(grammar)}
    end
  end
end

describe "vendor parameterized call suffix composition" do
  it "accepts suffixes on calls in ordinary RHS, parameterized definitions and nested arguments" do
    source = File.read(File.join(__DIR__, "fixtures", "vendor", "suffix_composition.y"))
      .sub("%union { int i; }\n", "").gsub("<i>", "")
    expanded = source
      .sub("terminated(X, ';')*", "list(terminated(X, ';'))")
      .sub("preceded('=', A)?", "option(preceded('=', A))")
      .sub("delimited('(', A, ')')+", "nonempty_list(delimited('(', A, ')'))")
    expected = VendorSuffixContract.signature(expanded)
    expected.should_not be_empty
    VendorSuffixContract.signature(source).should eq(expected)
  end

  it "keeps aliases and tags on the outer suffix call" do
    source = File.read(File.join(__DIR__, "fixtures", "vendor", "suffix_composition.y"))
    file = Lrama::Lexer::GrammarFile.new("suffix.y", source)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
    option = grammar.rule_builders.first.rhs.first.as(Lrama::Grammar::Node::RuleRhs::InstantiateRule)
    option.name.should eq("option")
    option.alias_name.should eq("value")
    tag = option.lhs_tag || raise "Outer suffix call is missing its tag"
    tag.s_value.should eq("<i>")
    preceded = option.args.first.as(Lrama::Grammar::Node::RuleRhs::InstantiateRule)
    preceded.name.should eq("preceded")
    preceded.alias_name.should be_nil
    preceded.lhs_tag.should be_nil
    block = grammar.rule_builders.first.rhs[1].as(Lrama::Grammar::Node::RuleRhs::InstantiateRule)
    nested = block.args.first.as(Lrama::Grammar::Node::RuleRhs::InstantiateRule)
    nested.name.should eq("nonempty_list")
    nested.args.first.name.should eq("delimited")
    definition = grammar.parameterized_rules.find! { |rule| rule.name == "block" }
    repeated = definition.rhs.first.symbols[1].as(Lrama::Grammar::Node::RuleRhs::InstantiateRule)
    repeated.name.should eq("list")
    repeated.args.first.name.should eq("terminated")
  end
end

describe "typed vendor suffix equivalence" do
  it "matches explicit standard-library calls with nested arguments, aliases and tags" do
    source = File.read(File.join(__DIR__, "fixtures", "vendor", "suffix_composition.y"))
    expanded = source
      .sub("terminated(X, ';')*", "list(terminated(X, ';'))")
      .sub("preceded('=', A)?", "option(preceded('=', A))")
      .sub("delimited('(', A, ')')+", "nonempty_list(delimited('(', A, ')'))")
    expected = VendorSuffixContract.signature(expanded)
    expected.should_not be_empty
    VendorSuffixContract.signature(source).should eq(expected)
  end
end
