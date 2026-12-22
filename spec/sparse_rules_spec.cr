require "./spec_helper"

private class ProjectedSparseRule < Lrama::Grammar::Rule
  getter projected_rhs = [] of Lrama::Grammar::Symbol
  getter projected_raw_rhs = [] of Lrama::Grammar::Symbol::Id

  def rhs : Array(Lrama::Grammar::Symbol)
    projected_rhs
  end

  def _rhs : Array(Lrama::Grammar::Symbol::Id)
    projected_raw_rhs
  end
end

describe "Sparse rule RHS contracts" do
  it "retains nil for omitted raw RHS metadata" do
    Lrama::Grammar::Rule.new._rhs.should be_nil
  end

  it "retains nil for an omitted resolved RHS" do
    Lrama::Grammar::Rule.new.rhs.should be_nil
  end

  it "distinguishes absent RHS metadata from an explicit empty production" do
    missing = Lrama::Grammar::Rule.new
    empty = Lrama::Grammar::Rule.new(rhs: [] of Lrama::Grammar::Symbol)
    missing.should_not eq(empty)
  end

  it "retains supplied raw and resolved array identities" do
    raw = [Lrama::Grammar::Symbol::Id.new(name: "NUM", kind: :ident)]
    resolved = [] of Lrama::Grammar::Symbol
    rule = Lrama::Grammar::Rule.new(_rhs: raw, rhs: resolved)
    rule._rhs.same?(raw).should be_true
    rule.rhs.same?(resolved).should be_true
    replacement = [] of Lrama::Grammar::Symbol::Id
    (rule._rhs = replacement).same?(replacement).should be_true
    rule._rhs.same?(replacement).should be_true
    rule.rhs.same?(resolved).should be_true
  end

  it "supports explicit nil construction and replacement without manufacturing arrays" do
    rule = Lrama::Grammar::Rule.new(_rhs: nil, rhs: nil)
    raw = [] of Lrama::Grammar::Symbol::Id
    resolved = [] of Lrama::Grammar::Symbol
    rule._rhs = raw
    rule.rhs = resolved
    rule._rhs!.same?(raw).should be_true
    rule.rhs!.same?(resolved).should be_true
    (rule._rhs = nil).should be_nil
    (rule.rhs = nil).should be_nil
    rule._rhs.should be_nil
    rule.rhs.should be_nil
    rule.should eq(Lrama::Grammar::Rule.new)
  end

  it "guards required arrays while preserving independent sparse queries" do
    rule = Lrama::Grammar::Rule.new
    rule.initial_rule?.should be_false
    rule.precedence.should be_nil
    rule.contains_at_reference?.should be_false
    rule.translated_code(Lrama::Grammar.new).should be_nil
    expect_raises(Exception, "Rule raw RHS is missing") { rule._rhs! }
    expect_raises(Exception, "Rule RHS is not resolved") { rule.rhs! }
    expect_raises(Exception, "Rule RHS is not resolved") { rule.empty_rule? }
    expect_raises(Exception, "Rule RHS is not resolved") { rule.to_diagrams }
    rule._rhs.should be_nil
    rule.rhs.should be_nil
  end

  it "translates literal and LHS-location actions without requiring resolved symbols" do
    grammar = Lrama::Grammar.new
    [
      {"literal();", "literal();"},
      {"@$;", "(yyloc);"},
      {"$<value>$;", "(yyval.value);"},
    ].each do |(text, expected)|
      rule = Lrama::Grammar::Rule.new(token_code: Lrama::Lexer::Token::UserCode.new(text))
      rule.translated_code(grammar).should eq(expected)
      rule.rhs.should be_nil
    end
  end

  it "uses explicit positions and tags without resolving missing RHS arrays" do
    code = Lrama::Lexer::Token::UserCode.new("$<value>1; @1; $:1;")
    rule = Lrama::Grammar::Rule.new(token_code: code, position_in_original_rule_rhs: 2)
    rule.translated_code(Lrama::Grammar.new).should eq("(yyvsp[-1].value); (yylsp[-1]); (-1 - 1);")
    rule.original_rule = Lrama::Grammar::Rule.new
    rule.translated_code(Lrama::Grammar.new).should eq("(yyvsp[-1].value); (yylsp[-1]); (-1 - 1);")
    rule.rhs.should be_nil
  end

  it "keeps checked readers consistent with overridden public projections" do
    rule = ProjectedSparseRule.new
    rule._rhs!.same?(rule.projected_raw_rhs).should be_true
    rule.rhs!.same?(rule.projected_rhs).should be_true
    rule.empty_rule?.should be_true
  end
end
