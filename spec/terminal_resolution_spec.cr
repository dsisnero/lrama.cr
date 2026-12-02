require "./spec_helper"

private def terminal_id(name : String, kind : Symbol = :ident)
  Lrama::Grammar::Symbol::Id.new(name: name, kind: kind)
end

private def terminal_parse(declarations : String, rhs : String = "")
  text = declarations + "\n%%\nstart: #{rhs};\n"
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("terminals.y", text))).parse
end

describe Lrama::Grammar::Symbols::Resolver do
  [false, true].each do |replace|
    it "rejects an occupied nonzero code without mutating its owner (replace=#{replace})" do
      resolver = Lrama::Grammar::Symbols::Resolver.new
      original = resolver.add_term(terminal_id("A"), token_id: 300)
      resolver.symbols
      expect_raises(Exception, "code 300 reassigned to token B") do
        resolver.add_term(terminal_id("B"), token_id: 300, replace: replace)
      end
      original.name.should eq("A")
      original.token_id.should eq(300)
      resolver.terms.should eq([original])
      resolver.symbols.should eq([original])
    end
  end

  it "merges missing metadata and preserves it on a repeated numbered token" do
    grammar = terminal_parse("%left PLUS\n%token <i> PLUS 300 \"+\"\n%token PLUS 300", "PLUS \"+\"")
    token = grammar.find_symbol_by_s_value!("PLUS")
    token.alias_name.should eq("\"+\"")
    token.tag.try(&.s_value).should eq("<i>")
    token.token_id.should eq(300)
    token.precedence.try(&.precedence).should eq(0)
    grammar.prepare
    grammar.rules.last.rhs.should eq([token, token])
  end

  it "rejects changing an existing code before merging alias metadata" do
    resolver = Lrama::Grammar::Symbols::Resolver.new
    original = resolver.add_term(terminal_id("A"), token_id: 300)
    expect_raises(Exception, "redefining code of token A") do
      resolver.add_term(terminal_id("A"), alias_name: "\"a\"", token_id: 301)
    end
    original.alias_name.should be_nil
    original.token_id.should eq(300)
  end

  it "reports both declaration sites for repeated types, even identical ones" do
    error = expect_raises(Exception, "%type redeclaration for PLUS") do
      terminal_parse("%token <i> PLUS\n%token <i> PLUS")
    end
    error.message.to_s.should contain("terminals.y:2:11:")
    error.message.to_s.should contain("terminals.y:1:7: previous declaration")
  end

  ["", "%token B\n"].each do |existing|
    it "attaches an extra literal to a later named token (#{existing.inspect})" do
      grammar = terminal_parse("%token A \"a\"\n%token A \"b\"\n#{existing}%token B \"b\"", "B \"b\"")
      grammar.prepare
      token = grammar.find_symbol_by_s_value!("B")
      token.alias_name.should eq("\"b\"")
      grammar.rules.last.rhs.should eq([token, token])
      grammar.terms.map(&.name).should eq(["YYEOF", "YYerror", "YYUNDEF", "A", "B"])
    end
  end

  it "renames an implicit literal in place and invalidates aggregate membership on deletion" do
    resolver = Lrama::Grammar::Symbols::Resolver.new
    literal = resolver.add_term(terminal_id("\"a\"", :string))
    resolver.symbols
    named = resolver.add_term(terminal_id("A"), alias_name: "\"a\"")
    named.same?(literal).should be_true
    resolver.symbols.should eq([named])
    removed = resolver.add_term(terminal_id("\"b\"", :string))
    extra = resolver.add_term(terminal_id("B"))
    resolver.symbols.should eq([named, removed, extra])
    resolver.add_term(terminal_id("B"), alias_name: "\"b\"").same?(extra).should be_true
    resolver.symbols.should eq([named, extra])
  end

  it "uses the existing EOF object for code zero and removes an extra literal" do
    grammar = terminal_parse("%token A \"a\"\n%token A \"b\"\n%token END 0 \"b\"", "A")
    eof = grammar.eof_symbol
    grammar.prepare
    grammar.eof_symbol.same?(eof).should be_true
    grammar.eof_symbol.try(&.name).should eq("END")
    grammar.terms.count { |symbol| symbol.token_id == 0 }.should eq(1)
    grammar.terms.map(&.name).should eq(["END", "YYerror", "YYUNDEF", "A"])
  end
end
