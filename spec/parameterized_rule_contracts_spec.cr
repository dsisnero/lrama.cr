require "./spec_helper"

private def parameter_contract_location
  Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("parameter.y", "X"), 1, 0, 1, 1)
end

private def parameter_contract_parameters
  [Lrama::Lexer::Token::Ident.new("X", parameter_contract_location)] of Lrama::Lexer::Token::Base
end

describe Lrama::Grammar::Parameterized::Rule do
  it "accepts source is_inline keywords and retains tag/array identity" do
    parameters = parameter_contract_parameters
    rhs = [Lrama::Grammar::Parameterized::Rhs.new]
    tag = Lrama::Lexer::Token::Tag.new("<value>", parameter_contract_location)
    rule = Lrama::Grammar::Parameterized::Rule.new("wrap", parameters, rhs, tag: tag, is_inline: true)
    rule.inline?.should be_true
    rule.parameters.same?(parameters).should be_true
    rule.rhs.same?(rhs).should be_true
    rule.tag.same?(tag).should be_true
    Lrama::Grammar::Parameterized::Rule.new("wrap", parameters, rhs, is_inline: false).inline?.should be_false
  end

  it "captures arity but displays current shared parameters through IO" do
    parameters = parameter_contract_parameters
    rhs = [] of Lrama::Grammar::Parameterized::Rhs
    rule = Lrama::Grammar::Parameterized::Rule.new("wrap", parameters, rhs)
    rule.inline?.should be_false
    rule.tag.should be_nil
    rule.required_parameters_count.should eq(1)
    parameters << Lrama::Lexer::Token::Ident.new("Y", parameter_contract_location)
    rhs << Lrama::Grammar::Parameterized::Rhs.new
    rule.required_parameters_count.should eq(1)
    rule.to_s.should eq("wrap(X, Y)")
    String.build { |io| io << rule }.should eq("wrap(X, Y)")
    rule.rhs.same?(rhs).should be_true
  end

  it "preserves legacy native flags and gives explicit source keywords priority" do
    parameters = parameter_contract_parameters
    rhs = [] of Lrama::Grammar::Parameterized::Rhs
    Lrama::Grammar::Parameterized::Rule.new("wrap", parameters, rhs, nil, true).inline?.should be_true
    Lrama::Grammar::Parameterized::Rule.new("wrap", parameters, rhs, inline: true).inline?.should be_true
    Lrama::Grammar::Parameterized::Rule.new("wrap", parameters, rhs, inline: true, is_inline: false).inline?.should be_false
    Lrama::Grammar::Parameterized::Rule.new("wrap", parameters, rhs, inline: false, is_inline: true).inline?.should be_true
  end
end

describe Lrama::Grammar::Parameterized::Rhs do
  it "keeps default and replacement field identities" do
    rhs = Lrama::Grammar::Parameterized::Rhs.new
    rhs.symbols.should be_empty
    rhs.action.should be_nil
    rhs.precedence_sym.should be_nil
    symbols = [] of Lrama::Grammar::Node::RuleRhs::Value
    token = Lrama::Lexer::Token::UserCode.new("$$ = $X;", parameter_contract_location)
    action = Lrama::Grammar::Node::RuleRhs::Action.new(code: token, location: parameter_contract_location)
    rhs.symbols = symbols
    rhs.action = action
    rhs.symbols.same?(symbols).should be_true
    rhs.action.same?(action).should be_true
    rhs.action = nil
    rhs.action.should be_nil
  end
end

describe "Parameterized inline lowering" do
  it "preserves Unicode text while substituting positional inline expressions" do
    text = "%token A B\n%rule %inline pick(X): X { 42 };\n%%\nstart: pick(A) B { /* é中 */ $$ = f($1, $2); };\n"
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("parameter.y", text))).parse
    grammar.prepare
    grammar.rules.last.token_code.try(&.s_value).should eq(" /* é中 */ $$ = f( 42 , $2); ")
  end
end
