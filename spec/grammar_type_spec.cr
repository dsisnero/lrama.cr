require "./spec_helper"

private class SpecializedGrammarType < Lrama::Grammar::Type
end

private def grammar_type_location(path : String = "type.y")
  file = Lrama::Lexer::GrammarFile.new(path, "expr <i>")
  Lrama::Lexer::Location.new(file, 1, 0, 1, 8)
end

private def grammar_type(id : String = "expr", tag : String = "<i>", path : String = "type.y")
  location = grammar_type_location(path)
  Lrama::Grammar::Type.new(
    id: Lrama::Lexer::Token::Ident.new(id, location),
    tag: Lrama::Lexer::Token::Tag.new(tag, location)
  )
end

# Old b5eba1e domain/equality characterization, retained as regression evidence.
# Current 6e5d75d Type takes Symbol::Id and a nullable tag; revalidation is queued.
describe Lrama::Grammar::Type do
  it "retains the id and tag supplied by the named constructor" do
    location = grammar_type_location
    id = Lrama::Lexer::Token::Ident.new("expr", location)
    tag = Lrama::Lexer::Token::Tag.new("<i>", location)
    value = Lrama::Grammar::Type.new(id: id, tag: tag)
    value.id.same?(id).should be_true
    value.tag.same?(tag).should be_true
    value.should eq(value)
  end

  it "compares separate instances by id and tag values" do
    left = grammar_type
    right = grammar_type
    left.same?(right).should be_false
    left.should eq(right)
    right.should eq(left)
  end

  it "ignores token locations just as token equality does" do
    grammar_type(path: "first.y").should eq(grammar_type(path: "second.y"))
  end

  it "distinguishes different id and tag values" do
    grammar_type.should_not eq(grammar_type(id: "other"))
    grammar_type.should_not eq(grammar_type(tag: "<other>"))
  end

  it "preserves id token class distinctions" do
    location = grammar_type_location
    value = Lrama::Grammar::Type.new(
      Lrama::Lexer::Token::Str.new("expr", location),
      Lrama::Lexer::Token::Tag.new("<i>", location)
    )
    grammar_type.should_not eq(value)
  end

  it "requires the same runtime type while allowing equal subclass instances" do
    location = grammar_type_location
    first = SpecializedGrammarType.new(
      Lrama::Lexer::Token::Ident.new("expr", location),
      Lrama::Lexer::Token::Tag.new("<i>", location)
    )
    second = SpecializedGrammarType.new(first.id, first.tag)
    grammar_type.should_not eq(first)
    first.should_not eq(grammar_type)
    first.should eq(second)
  end

  it "does not compare equal to nil or an unrelated value" do
    value = grammar_type
    value.should_not eq(nil)
    value.should_not eq("expr")
  end

  it "compares parsed type declarations with separately constructed expectations" do
    text = "%type <i> expr\n%%\nexpr: ;\n%%\n"
    file = Lrama::Lexer::GrammarFile.new("parsed.y", text)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
    grammar.types.should eq([grammar_type])
  end
end
