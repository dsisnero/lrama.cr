require "./spec_helper"
require "json"

private def registry_rule(name : String, inline = false)
  Lrama::Grammar::Parameterized::Rule.new(name, [] of Lrama::Lexer::Token::Base, [] of Lrama::Grammar::Parameterized::Rhs, is_inline: inline)
end

describe "Programmatic parameterized registry" do
  it "exposes the exact replacement resolver array through the root" do
    grammar = Lrama::Grammar.new
    replacement = [registry_rule("replacement")]
    grammar.parameterized_resolver.rules = replacement
    grammar.parameterized_rules.same?(replacement).should be_true
    grammar.parameterized_rules.first.same?(replacement.first).should be_true
  end

  it "appends to and returns the current canonical array" do
    grammar = Lrama::Grammar.new
    replacement = [registry_rule("first")]
    grammar.parameterized_resolver.rules = replacement
    second = registry_rule("second", true)
    result = grammar.add_parameterized_rule(second)
    result.same?(replacement).should be_true
    grammar.parameterized_rules.same?(result).should be_true
    replacement.map(&.name).should eq(["first", "second"])
    replacement.last.same?(second).should be_true
  end

  it "prepends into one fresh shared array and preserves input arrays" do
    grammar = Lrama::Grammar.new
    original = [registry_rule("user")]
    prefix = [registry_rule("library")]
    grammar.parameterized_resolver.rules = original
    result = grammar.prepend_parameterized_rules(prefix)
    result.same?(grammar.parameterized_rules).should be_true
    result.same?(grammar.parameterized_resolver.rules).should be_true
    result.same?(original).should be_false
    result.same?(prefix).should be_false
    result.map(&.name).should eq(["library", "user"])
    original.map(&.name).should eq(["user"])
    prefix.map(&.name).should eq(["library"])
    result.first.same?(prefix.first).should be_true
    result.last.same?(original.first).should be_true
  end

  it "copies for empty prefixes and safely concatenates an aliased prefix" do
    grammar = Lrama::Grammar.new
    original = [registry_rule("user")]
    grammar.parameterized_resolver.rules = original
    copied = grammar.prepend_parameterized_rules([] of Lrama::Grammar::Parameterized::Rule)
    copied.same?(original).should be_false
    copied.same?(grammar.parameterized_rules).should be_true
    doubled = grammar.prepend_parameterized_rules(copied)
    doubled.same?(copied).should be_false
    doubled.same?(grammar.parameterized_rules).should be_true
    doubled.map(&.name).should eq(["user", "user"])
    doubled[0].same?(doubled[1]).should be_true
    copied.size.should eq(1)
  end
end

private class RegistryReaderOverrideGrammar < Lrama::Grammar
  @public_view = Lrama::Grammar::Parameterized::Resolver.new

  def parameterized_resolver : Lrama::Grammar::Parameterized::Resolver
    @public_view
  end

  def stored_resolver : Lrama::Grammar::Parameterized::Resolver
    @parameterized_resolver
  end
end

describe "Registry root delegation" do
  it "uses the stored resolver when a subclass overrides its public reader" do
    grammar = RegistryReaderOverrideGrammar.new
    added = registry_rule("stored")
    grammar.add_parameterized_rule(added)
    prefix = [registry_rule("prefix")]
    result = grammar.prepend_parameterized_rules(prefix)
    grammar.parameterized_rules.same?(grammar.stored_resolver.rules).should be_true
    result.same?(grammar.stored_resolver.rules).should be_true
    grammar.stored_resolver.rules.map(&.name).should eq(["prefix", "stored"])
    grammar.parameterized_resolver.rules.should be_empty
  end
end

class Lrama::Grammar
  def registry_inline_validation_probe
    validate_inline_rules!
  end
end

describe "Replaced registry inline validation" do
  it "rejects newly injected cycles before expansion" do
    target = "%token A\n%%\nstart: spin(A);\n"
    donor = "%token A\n%rule %inline spin(X): spin(X);\n%%\ndonor: A;\n"
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("target.y", target))).parse
    definitions = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("donor.y", donor))).parse.parameterized_rules
    grammar.parameterized_resolver.rules = definitions
    source = File.read_lines("spec/fixtures/vendor/recursion/oracle.jsonl").map { |line| JSON.parse(line) }.find { |row| row["name"].as_s == "injected donor" } || raise "Missing source observation"
    expected = source["value"][2].as_s
    expect_raises(Lrama::Grammar::Inline::Validator::RecursiveInlineError) { grammar.registry_inline_validation_probe }.message.should eq(expected)
    expect_raises(Lrama::Grammar::Inline::Validator::RecursiveInlineError) { grammar.prepare }.message.should eq(expected)
  end
end
