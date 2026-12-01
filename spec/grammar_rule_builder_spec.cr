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
  it "numbers references without marking ordinary symbol tokens" do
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

    builder.rhs.first.as(Lrama::Grammar::Node::RuleRhs::Symbol).token.referred?.should be_false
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
    builder.rhs.first.as(Lrama::Grammar::Node::RuleRhs::Symbol).token.referred?.should be_false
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

describe Lrama::Grammar::RuleBuilder do
  it "accepts the maximum rule ID and rejects the next without wrapping or skipping it" do
    counter = Lrama::Grammar::Counter.new(Int32::MAX)
    location = rule_builder_location
    first = Lrama::Grammar::RuleBuilder.new(counter, Lrama::Grammar::Counter.new(1), Lrama::Grammar::Parameterized::Resolver.new)
    first.lhs = Lrama::Lexer::Token::Ident.new("expr", location)
    first.complete_input
    first.setup_rules
    first.rules.first.id.should eq(Int32::MAX)
    second = Lrama::Grammar::RuleBuilder.new(counter, Lrama::Grammar::Counter.new(1), Lrama::Grammar::Parameterized::Resolver.new)
    second.lhs = Lrama::Lexer::Token::Ident.new("other", location)
    second.complete_input
    expect_raises(OverflowError, "Rule ID 2147483648 is outside the Int32 range") { second.setup_rules }
    second.rules.should be_empty
    counter.increment.should eq(2_147_483_648_i64)
  end

  it "preserves arbitrary-size midrule names while keeping rule IDs bounded" do
    location = rule_builder_location
    seed = BigInt.new("340282366920938463463374607431768211456")
    builder = Lrama::Grammar::RuleBuilder.new(
      Lrama::Grammar::Counter.new(0), Lrama::Grammar::Counter.new(seed), Lrama::Grammar::Parameterized::Resolver.new
    )
    builder.lhs = Lrama::Lexer::Token::Ident.new("expr", location)
    builder.add_rhs(Lrama::Lexer::Token::Ident.new("first", location))
    builder.user_code = Lrama::Lexer::Token::UserCode.new("1", location)
    builder.add_rhs(Lrama::Lexer::Token::Ident.new("second", location))
    builder.complete_input
    builder.setup_rules
    builder.rules.map(&.id).should eq([0, 1])
    builder.rules.first._lhs.try(&.s_value).should eq("$@#{seed}")
    builder.rules.last._rhs.map(&.s_value).should eq(["first", "$@#{seed}", "second"])
    builder.midrule_action_counter.increment.should eq(seed + 1)
  end
end
