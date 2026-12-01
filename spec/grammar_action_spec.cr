require "./spec_helper"

private def action_location(line : Int32 = 1)
  file = Lrama::Lexer::GrammarFile.new("actions.y", "$X")
  Lrama::Lexer::Location.new(file, line, 0, line, 2)
end

private def action_symbol(name : String, location : Lrama::Lexer::Location, alias_name : String? = nil)
  Lrama::Grammar::Node::RuleRhs::Symbol.new(
    token: Lrama::Lexer::Token::Ident.new(name, location), alias_name: alias_name, location: location
  )
end

describe Lrama::Grammar::Node::RuleRhs::Action do
  it "retains wrapper metadata separately from the user code location" do
    code_location = action_location
    wrapper_location = action_location(3)
    code = Lrama::Lexer::Token::UserCode.new("$X", code_location)
    tag = Lrama::Lexer::Token::Tag.new("<i>", code_location)
    action = Lrama::Grammar::Node::RuleRhs::Action.new(code: code, alias_name: "result", tag: tag, location: wrapper_location)
    action.code.same?(code).should be_true
    action.tag.same?(tag).should be_true
    action.alias_name.should eq("result")
    action.location.same?(wrapper_location).should be_true
    action.loc.same?(wrapper_location).should be_true
    action.code.location.same?(code_location).should be_true
  end
end

describe Lrama::Grammar::Parameterized::Rhs do
  it "resolves a fresh action without losing metadata or changing the template" do
    location = action_location
    wrapper_location = action_location(3)
    parameter = Lrama::Lexer::Token::Ident.new("X", location)
    argument = action_symbol("NUM", location)
    rhs = Lrama::Grammar::Parameterized::Rhs.new
    rhs.symbols << action_symbol("X", location)
    code = Lrama::Lexer::Token::UserCode.new("$X + $other + $1", location)
    retained = code.references.first
    tag = Lrama::Lexer::Token::Tag.new("<i>", location)
    template = Lrama::Grammar::Node::RuleRhs::Action.new(code: code, alias_name: "result", tag: tag, location: wrapper_location)
    rhs.action = template
    binding = Lrama::Grammar::Binding.new([parameter] of Lrama::Lexer::Token::Base, [argument] of Lrama::Grammar::Node::RuleRhs::Value)
    resolved = rhs.resolve_action(binding) || raise "Expected action"
    resolved.same?(template).should be_false
    resolved.code.same?(code).should be_false
    resolved.code.s_value.should eq(code.s_value)
    resolved.code.references.map(&.name).should eq(["NUM", "other", nil])
    resolved.code.references.last.number.should eq(1)
    resolved.alias_name.should eq("result")
    resolved.tag.same?(tag).should be_true
    resolved.location.same?(wrapper_location).should be_true
    resolved.code.location.same?(location).should be_true
    retained.name.should eq("X")
    rhs.action.same?(template).should be_true
  end
end

describe Lrama::Grammar::Binding do
  it "preserves aliases and nested argument metadata during substitution" do
    location = action_location
    argument_location = action_location(5)
    parameter = Lrama::Lexer::Token::Ident.new("X", location)
    tag = Lrama::Lexer::Token::Tag.new("<i>", location)
    args = [action_symbol("NUM", location)] of Lrama::Grammar::Node::RuleRhs::Value
    actual = Lrama::Grammar::Node::RuleRhs::InstantiateRule.new(name: "inner", args: args, alias_name: "actual", lhs_tag: tag, location: argument_location)
    binding = Lrama::Grammar::Binding.new([parameter] of Lrama::Lexer::Token::Base, [actual] of Lrama::Grammar::Node::RuleRhs::Value)
    occurrence = action_symbol("X", location, "use")
    substituted = binding.resolve_symbol(occurrence).as(Lrama::Grammar::Node::RuleRhs::InstantiateRule)
    substituted.alias_name.should eq("use")
    substituted.location.same?(argument_location).should be_true
    substituted.lhs_tag.same?(tag).should be_true
    substituted.args.same?(args).should be_true
    actual.alias_name.should eq("actual")
    call = Lrama::Grammar::Node::RuleRhs::InstantiateRule.new(name: "outer", args: [occurrence] of Lrama::Grammar::Node::RuleRhs::Value, alias_name: "call", location: location)
    resolved = binding.resolve_symbol(call).as(Lrama::Grammar::Node::RuleRhs::InstantiateRule)
    resolved.alias_name.should eq("call")
    resolved.args.first.as(Lrama::Grammar::Node::RuleRhs::InstantiateRule).alias_name.should eq("use")
    binding.concatenated_args_str(call).should eq("outer_inner_NUM")
  end
end

describe Lrama::Grammar::Inline::Resolver do
  it "rewrites reference spans without replacing numeric prefixes or losing action metadata" do
    location = action_location
    rhs = Lrama::Grammar::Parameterized::Rhs.new
    rhs.symbols.concat([action_symbol("a", location), action_symbol("b", location)])
    rhs.action = Lrama::Grammar::Node::RuleRhs::Action.new(code: Lrama::Lexer::Token::UserCode.new("VALUE", location), location: location)
    resolver = Lrama::Grammar::Parameterized::Resolver.new
    resolver.add_rule(Lrama::Grammar::Parameterized::Rule.new("inline_one", [] of Lrama::Lexer::Token::Base, [rhs], inline: true))
    builder = Lrama::Grammar::RuleBuilder.new(Lrama::Grammar::Counter.new(0), Lrama::Grammar::Counter.new(1), resolver)
    builder.lhs = Lrama::Lexer::Token::Ident.new("expr", location)
    builder.add_rhs(action_symbol("inline_one", location))
    9.times { |index| builder.add_rhs(action_symbol("t#{index}", location)) }
    tag = Lrama::Lexer::Token::Tag.new("<i>", location)
    wrapper_location = action_location(3)
    code = Lrama::Lexer::Token::UserCode.new("$1 + $10 + @1 + @10 + $<i>1", location)
    builder.add_rhs(Lrama::Grammar::Node::RuleRhs::Action.new(code: code, alias_name: "result", tag: tag, location: wrapper_location))
    builder.complete_input
    resolved = Lrama::Grammar::Inline::Resolver.new(builder).resolve.first.action || raise "Expected action"
    resolved.code.s_value.should eq("VALUE + $11 + @2 + @11 + VALUE")
    resolved.alias_name.should eq("result")
    resolved.tag.same?(tag).should be_true
    resolved.location.same?(wrapper_location).should be_true
    resolved.code.location.same?(location).should be_true
    code.s_value.should eq("$1 + $10 + @1 + @10 + $<i>1")
  end
end

describe Lrama::GrammarParser do
  it "retains named tagged midrule actions through reference numbering and lowering" do
    text = "%token NUM\n%%\nexpr: NUM { $1 }[mid]<i> NUM { $mid };\n%%\n"
    file = Lrama::Lexer::GrammarFile.new("midrule.y", text)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
    action = grammar.rule_builders.first.rhs[1].as(Lrama::Grammar::Node::RuleRhs::Action)
    action.alias_name.should eq("mid")
    action.tag.try(&.s_value).should eq("<i>")
    grammar.prepare
    derived = grammar.rules.find { |rule| rule.position_in_original_rule_rhs == 1 } || raise "Expected midrule"
    derived._lhs.try(&.s_value).should eq("@1")
    derived.lhs_tag.try(&.s_value).should eq("<i>")
    action.code.referred?.should be_true
  end

  it "rejects forward named references in an intermediate action" do
    text = "%token NUM\n%%\nexpr: { $later } NUM[later];\n%%\n"
    file = Lrama::Lexer::GrammarFile.new("forward.y", text)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
    expect_raises(ParseError, "Can not refer following component. 2 >= 1.") { grammar.prepare }
  end
end

describe Lrama::GrammarParser do
  it "permits an explicit empty production with a final action" do
    text = "%%\nexpr: %empty { 1 };\n%%\n"
    file = Lrama::Lexer::GrammarFile.new("empty_action.y", text)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
    grammar.prepare
    rule = grammar.rules.find { |entry| entry.lhs.try(&.name) == "expr" } || raise "Expected rule"
    rule.empty_rule?.should be_true
    rule.token_code.try(&.s_value.strip).should eq("1")
  end
end

describe Lrama::GrammarParser do
  it "distinguishes final actions after precedence from midrule actions before it" do
    ["NUM %prec P { $1 }", "NUM { $1 } %prec P"].each_with_index do |rhs, index|
      text = "%token NUM\n%precedence P\n%%\nexpr: #{rhs};\n%%\n"
      file = Lrama::Lexer::GrammarFile.new("precedence_action.y", text)
      grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
      grammar.prepare
      rule = grammar.rules.find { |entry| entry.lhs.try(&.name) == "expr" } || raise "Expected rule"
      if index == 0
        rule.token_code.try(&.s_value.strip).should eq("$1")
      else
        rule.token_code.should be_nil
        grammar.rules.any? { |entry| !entry.position_in_original_rule_rhs.nil? }.should be_true
      end
    end
  end
end
