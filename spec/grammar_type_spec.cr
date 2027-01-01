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
    id: Lrama::Grammar::Symbol::Id.new(name: id, kind: :ident),
    tag: Lrama::Lexer::Token::Tag.new(tag, location)
  )
end

# Current 6e5d75d identity/equality and nullable-tag characterization.
describe Lrama::Grammar::Type do
  it "retains the id and tag supplied by the named constructor" do
    location = grammar_type_location
    id = Lrama::Grammar::Symbol::Id.new(name: "expr", kind: :ident)
    tag = Lrama::Lexer::Token::Tag.new("<i>", location)
    value = Lrama::Grammar::Type.new(id: id, tag: tag)
    value.id.same?(id).should be_true
    value.tag.try(&.same?(tag)).should be_true
    value.should eq(value)
  end

  it "compares separate instances by id and tag values" do
    left = grammar_type
    right = grammar_type
    left.same?(right).should be_false
    left.should eq(right)
    right.should eq(left)
  end

  it "ignores tag token locations" do
    grammar_type(path: "first.y").should eq(grammar_type(path: "second.y"))
  end

  it "distinguishes different id and tag values" do
    grammar_type.should_not eq(grammar_type(id: "other"))
    grammar_type.should_not eq(grammar_type(tag: "<other>"))
  end

  it "preserves symbol identity kind distinctions" do
    location = grammar_type_location
    value = Lrama::Grammar::Type.new(
      id: Lrama::Grammar::Symbol::Id.new(name: "expr", kind: :string),
      tag: Lrama::Lexer::Token::Tag.new("<i>", location)
    )
    grammar_type.should_not eq(value)
  end

  it "requires the same runtime type while allowing equal subclass instances" do
    location = grammar_type_location
    first = SpecializedGrammarType.new(
      id: Lrama::Grammar::Symbol::Id.new(name: "expr", kind: :ident),
      tag: Lrama::Lexer::Token::Tag.new("<i>", location)
    )
    second = SpecializedGrammarType.new(id: first.id, tag: first.tag)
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

  it "retains nullable tags and compares them by value" do
    id = Lrama::Grammar::Symbol::Id.new(name: "expr", kind: :ident)
    first = Lrama::Grammar::Type.new(id: id, tag: nil)
    first.id.same?(id).should be_true
    first.tag.should be_nil
    first.should eq(Lrama::Grammar::Type.new(id: id, tag: nil))
    first.should_not eq(grammar_type)
  end

  it "ignores untagged parsed declarations after a tagged declaration" do
    ["type", "nterm"].each do |directive|
      text = "%#{directive} <i> expr\n%#{directive} expr\n%%\nexpr: ;\n%%\n"
      file = Lrama::Lexer::GrammarFile.new("nullable.y", text)
      grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
      grammar.types.size.should eq(1)
      grammar.types.last.tag.try(&.s_value).should eq("<i>")
      grammar.prepare
      grammar.find_symbol_by_s_value!("expr").tag.try(&.s_value).should eq("<i>")
    end
  end
end
