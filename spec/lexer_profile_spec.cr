require "./spec_helper"

private def build_profile_tables(text : String) : Tuple(Lrama::LexerSpec, Lrama::LexerBuilder::TablesByState)
  file = Lrama::Lexer::GrammarFile.new("profile.crg", text)
  ast = Lrama::Crg::Parser.new(file).parse
  grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, false).lower
  grammar.prepare
  grammar.validate!
  spec = grammar.lexer_spec || raise "Missing lexer spec"
  {spec, Lrama::LexerBuilder.new(spec).build}
end

describe Lrama::Runtime::TokenProfile do
  it "normalizes token symbols" do
    profile = Lrama::Runtime::TokenProfile.new([3, 1, 3, 2])
    profile.symbols.should eq([1, 2, 3])
    profile.includes?(2).should be_true
    profile.includes?(4).should be_false
    Lrama::Runtime::TokenProfile.new([] of Int32).empty?.should be_true
  end
end

describe Lrama::LexerBuilder do
  it "records every accepting rule for each DFA state" do
    text = <<-CRG
      grammar Profiles
        start start
        tokens do
          token A : String = /a/
          token B : String = /a/
        end
        rule start : String
          | a: A => a
          | b: B => b
        end
      end
      CRG
    _spec, tables = build_profile_tables(text)
    table = tables.tables.first
    table.accept_rules.should contain([0, 1])
    table.accept.should contain(0)
  end
end
