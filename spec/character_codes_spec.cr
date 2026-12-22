require "json"
require "./spec_helper"

private def character_parse(text : String)
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("character.y", text))).parse
end

describe "Character codes and allocation" do
  JSON.parse(File.read("spec/fixtures/characters/codes.json"))["parsed"].as_a.each do |entry|
    if literal = entry["literal"]?
      it "assigns the source code to #{literal.as_s}" do
        grammar = character_parse(entry["text"].as_s)
        grammar.prepare
        grammar.validate!
        symbol = grammar.find_symbol_by_s_value!(literal.as_s)
        symbol.token_id.should eq(entry["code"].as_i)
        grammar.rules.last.rhs.should eq([symbol])
      end
    elsif entry["range_error"]?
      it "rejects an out-of-range character during prepare: #{entry["name"].as_s}" do
        grammar = character_parse(entry["text"].as_s)
        expect_raises(Exception, "Character code must be between 1 and 255") { grammar.prepare }
      end
    end
  end

  it "allocates automatic codes above the largest explicit code and reserves error 256" do
    grammar = character_parse("%token HIGH 1000\n%token AUTO\n%%\nstart: AUTO;\n")
    grammar.prepare
    grammar.error_symbol.try(&.token_id).should eq(256)
    grammar.undef_symbol.try(&.token_id).should eq(1001)
    grammar.find_symbol_by_s_value!("AUTO").token_id.should eq(1002)
  end

  it "moves error above explicit codes when 256 is already occupied" do
    grammar = character_parse("%token OCCUPIED 256\n%%\nstart: OCCUPIED;\n")
    grammar.prepare
    grammar.error_symbol.try(&.token_id).should eq(257)
    grammar.undef_symbol.try(&.token_id).should eq(258)
  end

  it "rejects a named code colliding with equivalent character spellings" do
    ["'A'", "'\\101'", "'\\x41'"].each do |literal|
      grammar = character_parse("%token A 65\n%%\nstart: #{literal};\n")
      expect_raises(Exception, "code 65 reassigned to token #{literal}") { grammar.prepare }
    end
  end

  it "allows equivalent spellings to share a code and retains explicit character codes" do
    grammar = character_parse("%token '\\x41' 300\n%%\nstart: 'A' '\\101' '\\x41';\n")
    grammar.prepare
    grammar.rules.last.rhs!.map(&.token_id).should eq([65, 65, 300])
  end

  it "skips initially reserved symbol numbers across terminals and nonterminals" do
    resolver = Lrama::Grammar::Symbols::Resolver.new
    first = resolver.add_term(Lrama::Grammar::Symbol::Id.new(name: "A", kind: :ident))
    first.number = 4
    second = resolver.add_term(Lrama::Grammar::Symbol::Id.new(name: "B", kind: :ident))
    nterm = resolver.add_nterm(Lrama::Grammar::Symbol::Id.new(name: "root", kind: :ident))
    resolver.fill_symbol_number
    [first.number, second.number, nterm.number].should eq([4, 3, 5])
    resolver.fill_symbol_number
    [first.number, second.number, nterm.number].should eq([4, 3, 5])
  end

  it "rejects automatic token codes beyond the native Int32 domain without wrapping" do
    resolver = Lrama::Grammar::Symbols::Resolver.new
    maximum = resolver.add_term(Lrama::Grammar::Symbol::Id.new(name: "MAX", kind: :ident), token_id: Int32::MAX)
    automatic = resolver.add_term(Lrama::Grammar::Symbol::Id.new(name: "AUTO", kind: :ident))
    expect_raises(OverflowError, "Token code exceeds native Int32 range: 2147483648") { resolver.fill_symbol_number }
    maximum.token_id.should eq(Int32::MAX)
    automatic.token_id.should be_nil
  end
end
