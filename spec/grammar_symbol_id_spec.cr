require "./spec_helper"

private class SpecializedSymbolId < Lrama::Grammar::Symbol::Id
end

describe Lrama::Grammar::Symbol::Id do
  it "compares identity by exact runtime class, kind and name" do
    first = Lrama::Grammar::Symbol::Id.new(name: "term", kind: :ident)
    first.should eq(Lrama::Grammar::Symbol::Id.new(name: "term", kind: :ident))
    first.should_not eq(Lrama::Grammar::Symbol::Id.new(name: "term", kind: :char))
    first.should_not eq(Lrama::Grammar::Symbol::Id.new(name: "other", kind: :ident))
    specialized = SpecializedSymbolId.new(name: "term", kind: :ident)
    first.should_not eq(specialized)
    specialized.should_not eq(first)
    specialized.should eq(SpecializedSymbolId.new(name: "term", kind: :ident))
    first.should_not eq(nil)
    first.should_not eq("term")
  end

  it "converts all three symbol token kinds without retaining source locations" do
    file = Lrama::Lexer::GrammarFile.new("id.y", "term")
    location = Lrama::Lexer::Location.new(file, 1, 0, 1, 4)
    tokens = [
      Lrama::Lexer::Token::Ident.new("term", location),
      Lrama::Lexer::Token::Char.new("'t'", location),
      Lrama::Lexer::Token::Str.new("\"term\"", location),
    ]
    ids = tokens.map { |token| Lrama::Grammar::Symbol::Id.from_token(token) }
    ids.map(&.name).should eq(["term", "'t'", "\"term\""])
    ids.map(&.kind).should eq([:ident, :char, :string])
    ids.map(&.ident?).should eq([true, false, false])
    ids.map(&.char?).should eq([false, true, false])
    ids.first.responds_to?(:location).should be_false
    ids.first.responds_to?(:s_value).should be_false
    token = Lrama::Lexer::Token::Ident.new("term", Lrama::Lexer::Location.new(file, 2, 0, 2, 4))
    Lrama::Grammar::Symbol::Id.from_token(token).should eq(ids.first)
  end

  it "rejects tokens that cannot identify a symbol" do
    file = Lrama::Lexer::GrammarFile.new("id.y", "<i>")
    location = Lrama::Lexer::Location.new(file, 1, 0, 1, 3)
    expect_raises(Exception, "Unexpected symbol token: Lrama::Lexer::Token::Tag") do
      Lrama::Grammar::Symbol::Id.from_token(Lrama::Lexer::Token::Tag.new("<i>", location))
    end
  end
end
