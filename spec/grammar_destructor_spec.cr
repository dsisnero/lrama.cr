require "./spec_helper"

private def destructor_site
  Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("destructors.y", ""), 1, 0, 1, 0)
end

private def destructor_tag
  Lrama::Lexer::Token::Tag.new("<i>", destructor_site)
end

private def destructor_for(code : String, *names : String)
  targets = names.map do |name|
    if name.starts_with?('<')
      Lrama::Lexer::Token::Tag.new(name, destructor_site).as(Lrama::Lexer::Token::Base)
    else
      Lrama::Lexer::Token::Ident.new(name, destructor_site).as(Lrama::Lexer::Token::Base)
    end
  end.to_a
  Lrama::Grammar::Destructor.new(targets, Lrama::Lexer::Token::UserCode.new(code, destructor_site), 1)
end

# Ported from ruby/lrama's current resolver_spec.rb #fill_destructor contract.
describe "Resolver destructor binding" do
  [false, true].each do |tag_first|
    it "prefers named destructors over tag destructors with tag_first=#{tag_first}" do
      resolver = Lrama::Grammar::Symbols::Resolver.new
      term = resolver.add_term(Lrama::Grammar::Symbol::Id.new(name: "term", kind: :ident), tag: destructor_tag)
      nterm = resolver.add_nterm(Lrama::Grammar::Symbol::Id.new(name: "nterm", kind: :ident), tag: destructor_tag)
      other = resolver.add_term(Lrama::Grammar::Symbol::Id.new(name: "other", kind: :ident), tag: destructor_tag)
      untyped = resolver.add_term(Lrama::Grammar::Symbol::Id.new(name: "untyped", kind: :ident))
      named = destructor_for("named", "term", "nterm")
      tagged = destructor_for("tagged", "<i>")
      declarations = [named, tagged]
      declarations.reverse! if tag_first

      resolver.fill_destructor(declarations)

      term.destructor.same?(named).should be_true
      nterm.destructor.same?(named).should be_true
      other.destructor.same?(tagged).should be_true
      untyped.destructor.should be_nil
    end
  end

  it "uses the last matching declaration within each priority" do
    resolver = Lrama::Grammar::Symbols::Resolver.new
    named = resolver.add_term(Lrama::Grammar::Symbol::Id.new(name: "named", kind: :ident), tag: destructor_tag)
    tagged = resolver.add_nterm(Lrama::Grammar::Symbol::Id.new(name: "tagged", kind: :ident), tag: destructor_tag)
    last_named = destructor_for("last named", "named")
    last_tagged = destructor_for("last tagged", "<i>")
    resolver.fill_destructor([
      destructor_for("first named", "named"),
      destructor_for("first tagged", "<i>"),
      last_named,
      last_tagged,
    ])
    named.destructor.same?(last_named).should be_true
    tagged.destructor.same?(last_tagged).should be_true
  end

  it "matches identifier names rather than aliases or character and string identities" do
    resolver = Lrama::Grammar::Symbols::Resolver.new
    aliased = resolver.add_term(Lrama::Grammar::Symbol::Id.new(name: "REAL", kind: :ident), alias_name: "alias")
    character = resolver.add_term(Lrama::Grammar::Symbol::Id.new(name: "'a'", kind: :char), tag: destructor_tag)
    string = resolver.add_term(Lrama::Grammar::Symbol::Id.new(name: "\"text\"", kind: :string), tag: destructor_tag)
    tagged = destructor_for("tagged", "<i>")
    resolver.fill_destructor([tagged, destructor_for("unmatched", "alias", "'a'", "\"text\"")])
    aliased.destructor.should be_nil
    character.destructor.same?(tagged).should be_true
    string.destructor.same?(tagged).should be_true
  end

  it "retains an existing binding for an unmatched batch and applies later matching batches" do
    resolver = Lrama::Grammar::Symbols::Resolver.new
    term = resolver.add_term(Lrama::Grammar::Symbol::Id.new(name: "term", kind: :ident), tag: destructor_tag)
    named = destructor_for("named", "term")
    tagged = destructor_for("tagged", "<i>")
    resolver.fill_destructor([named])
    resolver.fill_destructor([] of Lrama::Grammar::Destructor)
    resolver.fill_destructor([destructor_for("unmatched", "other")])
    term.destructor.same?(named).should be_true
    resolver.fill_destructor([tagged])
    term.destructor.same?(tagged).should be_true
  end

  it "rejects unknown selector tokens before committing a pending named binding" do
    resolver = Lrama::Grammar::Symbols::Resolver.new
    term = resolver.add_term(Lrama::Grammar::Symbol::Id.new(name: "term", kind: :ident))
    original = destructor_for("original", "term")
    resolver.fill_destructor([original])
    invalid = Lrama::Grammar::Destructor.new(
      [Lrama::Lexer::Token::Char.new("'a'", destructor_site)] of Lrama::Lexer::Token::Base,
      Lrama::Lexer::Token::UserCode.new("invalid", destructor_site), 1
    )
    expect_raises(Exception, "Unknown token type. #{invalid}") do
      resolver.fill_destructor([destructor_for("pending", "term"), invalid])
    end
    term.destructor.same?(original).should be_true
  end

  [false, true].each do |tag_first|
    it "binds parsed terminal and nonterminal destructors during prepare with tag_first=#{tag_first}" do
      declarations = ["%destructor { named(); } NUM expr", "%destructor { tagged(); } <i>"]
      declarations.reverse! if tag_first
      text = "%token <i> NUM OTHER\n%type <i> expr\n#{declarations.join("\n")}\n%%\nexpr: NUM OTHER;\n"
      grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("destructors.y", text))).parse
      grammar.prepare
      grammar.validate!
      grammar.find_symbol_by_s_value!("NUM").destructor.try(&.token_code.s_value.strip).should eq("named();")
      grammar.find_symbol_by_s_value!("expr").destructor.try(&.token_code.s_value.strip).should eq("named();")
      grammar.find_symbol_by_s_value!("OTHER").destructor.try(&.token_code.s_value.strip).should eq("tagged();")
    end
  end
end
