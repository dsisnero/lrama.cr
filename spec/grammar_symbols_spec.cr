require "./spec_helper"

private def build_location(path : String)
  grammar_file = Lrama::Lexer::GrammarFile.new(path, "%%")
  Lrama::Lexer::Location.new(
    grammar_file: grammar_file,
    first_line: 1,
    first_column: 0,
    last_line: 1,
    last_column: 1
  )
end

describe Lrama::Grammar::Symbols::Resolver do
  it "adds terms and nterms and assigns token ids" do
    location = build_location("symbols.y")
    resolver = Lrama::Grammar::Symbols::Resolver.new

    term = resolver.add_term(Lrama::Lexer::Token::Char.new("'+'", location: location))
    nterm = resolver.add_nterm(Lrama::Lexer::Token::Ident.new("expr", location: location))

    resolver.fill_symbol_number

    term.term?.should be_true
    nterm.nterm?.should be_true
    term.token_id.should eq '+'.ord
    nterm.token_id.should eq 0
  end

  it "finds symbols by id and value" do
    location = build_location("symbols.y")
    resolver = Lrama::Grammar::Symbols::Resolver.new

    term_token = Lrama::Lexer::Token::Ident.new("TERM", location: location)
    resolver.add_term(term_token)

    resolver.find_symbol_by_id!(term_token).name.should eq "TERM"
    resolver.find_symbol_by_s_value!("TERM").name.should eq "TERM"
  end

  it "stores definition locations separately and retains the first available site" do
    file = Lrama::Lexer::GrammarFile.new("locations.y", "expr")
    first = Lrama::Lexer::Location.new(file, 3, 0, 3, 4)
    later = Lrama::Lexer::Location.new(file, 8, 0, 8, 4)
    resolver = Lrama::Grammar::Symbols::Resolver.new
    id = Lrama::Grammar::Symbol::Id.new(name: "expr", kind: :ident)
    symbol = resolver.add_nterm(id)
    resolver.nterm_location(symbol).should be_nil
    resolver.add_nterm(id, location: first).same?(symbol).should be_true
    resolver.add_nterm(Lrama::Lexer::Token::Ident.new("expr", later)).same?(symbol).should be_true
    resolver.nterm_location(symbol).should eq(first)
    symbol.id.same?(id).should be_true
  end

  it "resolves value identities and aliases without confusing token kinds" do
    resolver = Lrama::Grammar::Symbols::Resolver.new
    id = Lrama::Grammar::Symbol::Id.new(name: "TERM", kind: :ident)
    term = resolver.add_term(id, alias_name: "\"term\"")
    resolver.find_symbol_by_id!(Lrama::Grammar::Symbol::Id.new(name: "TERM", kind: :ident)).same?(term).should be_true
    resolver.find_symbol_by_id!(Lrama::Grammar::Symbol::Id.new(name: "\"term\"", kind: :string)).same?(term).should be_true
    resolver.find_symbol_by_id(Lrama::Grammar::Symbol::Id.new(name: "TERM", kind: :string)).should be_nil
  end
end
