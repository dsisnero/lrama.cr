require "./spec_helper"

private class SemanticPayload
  property number : Int32

  def initialize(@number : Int32)
  end
end

private struct SemanticStruct
  getter number : Int32

  def initialize(@number : Int32)
  end
end

describe "Typed runtime semantic tokens" do
  it "preserves a real object and source-location identity" do
    value = SemanticPayload.new(7)
    location = Lrama::Runtime::Location.new(1, 2, 1, 3)
    token = Lrama::Runtime::TypedToken(SemanticPayload).new(9, value, location)
    token.sym.should eq(9)
    token.value.should be(value)
    token.location.should eq(location)
    value.number = 12
    (token.value || raise "Missing payload").number.should eq(12)
  end

  it "supports nil values without replacing the declared channel" do
    token = Lrama::Runtime::TypedToken(SemanticPayload).new(0)
    token.value.should be_nil
    token.location.should be_nil
  end

  it "carries struct values and wider scalar types" do
    value = SemanticStruct.new(17)
    token = Lrama::Runtime::TypedToken(SemanticStruct).new(8, value)
    token.value.should eq(value)
    scalar = Lrama::Runtime::TypedToken(UInt128).new(8, UInt128::MAX)
    scalar.value.should eq(UInt128::MAX)
  end

  it "retains the existing primitive token API" do
    token = Lrama::Runtime::Token.new(4, 13)
    token.value.should eq(13)
    token.class.name.should eq("Lrama::Runtime::Token")
    token = Lrama::Runtime::Token.new(0)
    token.value.should be_nil
  end
end

private def render_semantic_types(declarations : String, name = "SemanticParser")
  text = "#{declarations}\n%%\nstart: NUM;\n"
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("types.y", text))).parse
  grammar.prepare
  states = Lrama::States.new(grammar)
  states.compute
  output = IO::Memory.new
  Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, name).render(output)
  output.to_s
end

describe "Generated semantic channels" do
  it "retains primitive and C member-tag compatibility" do
    ["%token <Int32> NUM", "%token <value.member> NUM"].each do |declarations|
      text = render_semantic_types(declarations)
      text.should contain("class SemanticParser < Lrama::Runtime::Parser")
      text.should_not contain("module SemanticParserSemanticTypes")
    end
  end

  it "collects declared custom value types without duplicates" do
    text = render_semantic_types("%token <Payload> NUM\n%type <Payload> start")
    text.should contain("alias Value = Lrama::Runtime::Value | Payload")
    text.should contain("Lrama::Runtime::TypedParser(::SemanticParserSemanticTypes::Value)")
    text.should contain("Array(::SemanticParserSemanticTypes::Value)")
  end

  it "keeps type aliases in the parser namespace for relative user types" do
    text = render_semantic_types("%token <Payload> NUM", "Scoped::Parser")
    text.should contain("module Scoped::ParserSemanticTypes")
    text.should contain("Lrama::Runtime::TypedParser(::Scoped::ParserSemanticTypes::Value)")
  end
end
