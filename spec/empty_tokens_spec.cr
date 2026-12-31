require "./spec_helper"

describe "Locationless empty-production tokens" do
  it "constructs an Empty token without inventing a location" do
    token = Lrama::Lexer::Token::Empty.new
    token.s_value.should eq("%empty")
    token.location.should be_nil
    token.loc.should be_nil
    token.to_s.should eq("value: `%empty`, location: ")
  end

  it "accepts explicit nil with the same fixed text and equality" do
    token = Lrama::Lexer::Token::Empty.new(location: nil)
    token.location.should be_nil
    token.should eq(Lrama::Lexer::Token::Empty.new)
    token.should_not eq(Lrama::Lexer::Token::Ident.new("%empty"))
  end

  it "retains an actual source occurrence through the located constructor" do
    file = Lrama::Lexer::GrammarFile.new("empty.y", "%empty")
    site = Lrama::Lexer::Location.new(file, 1, 0, 1, 6)
    token = Lrama::Lexer::Token::Empty.new(site)
    token.location!.same?(site).should be_true
    token.loc.same?(site).should be_true
    token.first_line.should eq(1)
    token.last_column.should eq(6)
    token.should eq(Lrama::Lexer::Token::Empty.new)
  end

  it "rejects a locationless token adapter before changing a builder" do
    grammar = Lrama::Grammar.new
    builder = grammar.create_rule_builder(grammar.rule_counter, grammar.midrule_action_counter)
    token = Lrama::Lexer::Token::Empty.new
    expect_raises(Exception, "Token has no source location") { token.first_line }
    expect_raises(Exception, "Token has no source location") { builder.add_rhs(token) }
    builder.rhs.should be_empty
    builder.line.should be_nil
    token.location.should be_nil
  end

  it "lowers a located Empty adapter into a nullable production" do
    file = Lrama::Lexer::GrammarFile.new("empty.y", "%token A\n%%\nstart: A;\n")
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
    original = grammar.rule_builders.first
    site = original.rhs.first.location
    builder = grammar.create_rule_builder(original.rule_counter, original.midrule_action_counter)
    builder.lhs = original.lhs
    builder.lhs_location = original.lhs_location
    builder.add_rhs(Lrama::Lexer::Token::Empty.new(site))
    builder.rhs.should be_empty
    builder.explicit_empty?.should be_true
    builder.line.should eq(site.first_line)
    builder.complete_input
    grammar.rule_builders = [builder]
    grammar.prepare
    grammar.rules.last._rhs!.should be_empty
    grammar.rules.last.nullable.should eq(true)
    grammar.rules.last.lineno.should eq(site.first_line)
  end

  it "keeps explicit empty syntax located and the prepared start nullable" do
    file = Lrama::Lexer::GrammarFile.new("empty.y", "%%\nstart: %empty;\n")
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
    grammar.rule_builders.first.rhs.should be_empty
    grammar.rule_builders.first.explicit_empty?.should be_true
    node = grammar.nodes.select(Lrama::Grammar::Node::Rule).first.rhs.first
    node.should be_a(Lrama::Grammar::Node::RuleRhs::Empty)
    node.location.first_line.should eq(2)
    node.location.first_column.should eq(7)
    grammar.prepare
    grammar.rules.last.nullable.should eq(true)
    grammar.rules.last.rhs!.should be_empty
  end
end
