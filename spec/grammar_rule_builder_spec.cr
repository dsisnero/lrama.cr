require "./spec_helper"

private def rule_builder_location
  grammar_file = Lrama::Lexer::GrammarFile.new("rule_builder.y", "%%")
  Lrama::Lexer::Location.new(
    grammar_file: grammar_file,
    first_line: 1,
    first_column: 0,
    last_line: 1,
    last_column: 1
  )
end

describe Lrama::Grammar::RuleBuilder do
  it "numbers references and marks referred rhs" do
    location = rule_builder_location
    resolver = Lrama::Grammar::Parameterized::Resolver.new
    rule_counter = Lrama::Grammar::Counter.new(0)
    midrule_counter = Lrama::Grammar::Counter.new(1)
    builder = Lrama::Grammar::RuleBuilder.new(rule_counter, midrule_counter, resolver)

    builder.lhs = Lrama::Lexer::Token::Ident.new("expr", location: location)
    builder.add_rhs(Lrama::Lexer::Token::Ident.new("a", location: location))
    builder.add_rhs(Lrama::Lexer::Token::Ident.new("b", location: location))
    builder.user_code = Lrama::Lexer::Token::UserCode.new("$1", location: location)
    builder.complete_input
    builder.setup_rules

    builder.rhs.first.referred?.should be_true
    builder.rules.size.should eq 1
  end
end

describe Lrama::Grammar::RuleBuilder do
  it "persists named reference numbering and lhs normalization in the action" do
    location = rule_builder_location
    builder = Lrama::Grammar::RuleBuilder.new(
      Lrama::Grammar::Counter.new(0),
      Lrama::Grammar::Counter.new(1),
      Lrama::Grammar::Parameterized::Resolver.new
    )
    builder.lhs = Lrama::Lexer::Token::Ident.new("expr", location)
    builder.add_rhs(Lrama::Lexer::Token::Ident.new("atom", location, alias_name: "item"))
    code = Lrama::Lexer::Token::UserCode.new("$item + $expr", location)
    builder.user_code = code
    retained = code.references.first
    builder.complete_input
    builder.setup_rules

    code.references.first.number.should eq(1)
    code.references.first.index.should eq(1)
    code.references.last.name.should eq("$")
    retained.number.should eq(1)
    retained.index.should eq(1)
    builder.rhs.first.referred?.should be_true
  end
end

describe Lrama::Grammar::RuleBuilder do
  it "reports a missing reference name as a grammar error" do
    file = Lrama::Lexer::GrammarFile.new("missing.y", "$missing")
    location = Lrama::Lexer::Location.new(file, 1, 0, 1, 8)
    builder = Lrama::Grammar::RuleBuilder.new(
      Lrama::Grammar::Counter.new(0),
      Lrama::Grammar::Counter.new(1),
      Lrama::Grammar::Parameterized::Resolver.new
    )
    builder.lhs = Lrama::Lexer::Token::Ident.new("expr", location)
    builder.add_rhs(Lrama::Lexer::Token::Ident.new("atom", location))
    builder.user_code = Lrama::Lexer::Token::UserCode.new("$missing", location)
    builder.complete_input
    expect_raises(ParseError, "Referring symbol `missing` is not found.") do
      builder.setup_rules
    end
  end
end
