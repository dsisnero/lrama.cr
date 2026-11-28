require "./spec_helper"

# Common contracts from pinned grammar/reference.rb. Shared-object mutation
# differs in the current port and remains an explicit, unresolved audit item.
describe Lrama::Grammar::Reference do
  it "retains supplied fields and defaults optional fields to nil" do
    reference = Lrama::Grammar::Reference.new(:dollar, 2, 6)
    reference.type.should eq(:dollar)
    reference.first_column.should eq(2)
    reference.last_column.should eq(6)
    reference.name.should be_nil
    reference.number.should be_nil
    reference.index.should be_nil
    reference.ex_tag.should be_nil
    reference.value.should be_nil
  end

  it "prefers a name over a numeric reference, including an empty name" do
    reference = Lrama::Grammar::Reference.new(:dollar, 0, 2, name: "expr", number: 1)
    reference.value.should eq("expr")
    reference.name = ""
    reference.value.should eq("")
  end

  it "uses a numeric reference when the name is absent, including zero" do
    reference = Lrama::Grammar::Reference.new(:at, 0, 2, number: 0)
    reference.value.should eq(0)
    reference.number = 2
    reference.index = 3
    reference.value.should eq(2)
    reference.index.should eq(3)
  end

  it "compares field values and distinguishes source spans" do
    first = Lrama::Grammar::Reference.new(:dollar, 1, 5, name: "expr", number: 1, index: 2)
    same = Lrama::Grammar::Reference.new(:dollar, 1, 5, name: "expr", number: 1, index: 2)
    different = Lrama::Grammar::Reference.new(:dollar, 1, 6, name: "expr", number: 1, index: 2)
    first.should eq(same)
    first.should_not eq(different)
  end
end

describe Lrama::Grammar::Reference do
  it "shares mutations through aliases and reference array iteration" do
    original = Lrama::Grammar::Reference.new(:dollar, 0, 2, name: "X")
    shared = original
    shared.name = "NUM"
    original.name.should eq("NUM")
    [original].each do |reference|
      reference.number = 2
      reference.index = 1
    end
    original.number.should eq(2)
    original.index.should eq(1)
  end

  it "can explicitly duplicate a reference without sharing its field updates" do
    original = Lrama::Grammar::Reference.new(:dollar, 0, 2, name: "X")
    copy = original.dup
    copy.name = "NUM"
    original.name.should eq("X")
    copy.name.should eq("NUM")
  end

  it "keeps equal references usable as native hash keys" do
    first = Lrama::Grammar::Reference.new(:dollar, 0, 2, name: "X")
    same = Lrama::Grammar::Reference.new(:dollar, 0, 2, name: "X")
    first.hash.should eq(same.hash)
    {first => 7}[same].should eq(7)
  end
end

private class SpecializedGrammarReference < Lrama::Grammar::Reference
end

describe Lrama::Grammar::Reference do
  it "exposes writers for every upstream Struct member" do
    file = Lrama::Lexer::GrammarFile.new("reference.y", "$<i>1")
    location = Lrama::Lexer::Location.new(file, 1, 0, 1, 5)
    tag = Lrama::Lexer::Token::Tag.new("<i>", location)
    reference = Lrama::Grammar::Reference.new(:dollar, 0, 2)
    shared = reference
    shared.type = :at
    shared.name = "expr"
    shared.number = 2
    shared.index = 3
    shared.ex_tag = tag
    shared.first_column = 1
    shared.last_column = 6
    reference.type.should eq(:at)
    reference.name.should eq("expr")
    reference.number.should eq(2)
    reference.index.should eq(3)
    reference.ex_tag.should eq(tag)
    reference.first_column.should eq(1)
    reference.last_column.should eq(6)
  end

  it "requires the same runtime class for field equality" do
    value = Lrama::Grammar::Reference.new(:dollar, 0, 2, name: "X")
    specialized = SpecializedGrammarReference.new(:dollar, 0, 2, name: "X")
    value.should_not eq(specialized)
    specialized.should_not eq(value)
    specialized.should eq(SpecializedGrammarReference.new(:dollar, 0, 2, name: "X"))
    value.should_not eq(nil)
  end

  it "hashes equal tag values consistently across distinct token objects" do
    file = Lrama::Lexer::GrammarFile.new("reference.y", "<i>")
    location = Lrama::Lexer::Location.new(file, 1, 0, 1, 3)
    first = Lrama::Grammar::Reference.new(:dollar, 0, 2, ex_tag: Lrama::Lexer::Token::Tag.new("<i>", location))
    same = Lrama::Grammar::Reference.new(:dollar, 0, 2, ex_tag: Lrama::Lexer::Token::Tag.new("<i>", location))
    first.should eq(same)
    first.hash.should eq(same.hash)
    {first => 7}[same].should eq(7)
  end
end
