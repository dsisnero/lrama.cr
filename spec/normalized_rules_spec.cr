require "./spec_helper"

private def normalized_grammar
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("normalized.y", "%token A B\n%%\nstart: item;\nitem: A | B;\n"))).parse
  grammar.prepare
  grammar
end

describe "Canonical normalized rule replacement" do
  it "retains the supplied array and shared rule identities" do
    grammar = normalized_grammar
    previous = grammar.rules
    replacement = previous.dup
    (grammar.rules = replacement).same?(replacement).should be_true
    grammar.rules.same?(replacement).should be_true
    grammar.rules.same?(previous).should be_false
    grammar.rules.last.same?(previous.last).should be_true
  end

  it "keeps the lookup index independent when the rules array is cleared" do
    grammar = normalized_grammar
    previous = grammar.rules
    index = grammar.sym_to_rules
    lhs = previous.last.lhs || raise "Missing LHS"
    bucket = grammar.find_rules_by_symbol!(lhs)
    replacement = [] of Lrama::Grammar::Rule
    grammar.rules = replacement
    grammar.rules.should be_empty
    previous.size.should eq(4)
    grammar.sym_to_rules.same?(index).should be_true
    grammar.find_rules_by_symbol!(lhs).same?(bucket).should be_true
    bucket.size.should eq(2)
  end
end

describe "Canonical normalized rule index replacement" do
  it "retains the supplied hash and bucket identities without replacing rules" do
    grammar = normalized_grammar
    rules = grammar.rules
    lhs = rules.last.lhs || raise "Missing LHS"
    number = lhs.number || raise "Missing number"
    bucket = [rules.last]
    replacement = {number => bucket}
    (grammar.sym_to_rules = replacement).same?(replacement).should be_true
    grammar.sym_to_rules.same?(replacement).should be_true
    grammar.rules.same?(rules).should be_true
    grammar.find_rules_by_symbol!(lhs).same?(bucket).should be_true
    bucket.clear
    grammar.find_rules_by_symbol!(lhs).should be_empty
    replacement.delete(number)
    grammar.find_rules_by_symbol(lhs).should be_nil
    expect_raises(Exception, "Rules for #{lhs} not found") { grammar.find_rules_by_symbol!(lhs) }
  end

  it "appends on explicit fill without clearing supplied buckets" do
    grammar = normalized_grammar
    rules = grammar.rules
    lhs = rules.last.lhs || raise "Missing LHS"
    number = lhs.number || raise "Missing number"
    bucket = [rules.last]
    replacement = {number => bucket}
    grammar.sym_to_rules = replacement
    grammar.fill_sym_to_rules.same?(rules).should be_true
    grammar.sym_to_rules.same?(replacement).should be_true
    bucket.map(&.id).should eq([3, 2, 3])
    grammar.fill_sym_to_rules
    bucket.map(&.id).should eq([3, 2, 3, 2, 3])
  end
end

describe "Normalized index native boundaries" do
  it "keeps optional lookup independent of a native Hash default" do
    grammar = normalized_grammar
    lhs = grammar.rules.last.lhs || raise "Missing LHS"
    number = lhs.number || raise "Missing number"
    bucket = [grammar.rules.last]
    grammar.sym_to_rules = Hash(Int32, Array(Lrama::Grammar::Rule)).new(bucket)
    grammar.find_rules_by_symbol(lhs).should be_nil
    grammar.sym_to_rules[number].same?(bucket).should be_true
  end

  it "skips unresolved rule LHS values during native explicit fill" do
    grammar = normalized_grammar
    replacement = [Lrama::Grammar::Rule.new]
    grammar.rules = replacement
    grammar.sym_to_rules = {} of Int32 => Array(Lrama::Grammar::Rule)
    grammar.fill_sym_to_rules.same?(replacement).should be_true
    grammar.sym_to_rules.should be_empty
  end
end
