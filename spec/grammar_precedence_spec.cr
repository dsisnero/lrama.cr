require "./spec_helper"

private def declaration_precedence(rank : Int32 = 1)
  file = Lrama::Lexer::GrammarFile.new("precedence.y", "PLUS")
  location = Lrama::Lexer::Location.new(file, 1, 0, 1, 4)
  symbol = Lrama::Grammar::Symbol.new(
    Lrama::Lexer::Token::Ident.new("PLUS", location), term: true
  )
  Lrama::Grammar::Precedence.new(symbol, "PLUS", :left, rank, 1)
end

private def declaration_conflict(precedence : Lrama::Grammar::Precedence)
  rule = Lrama::Grammar::Rule.new(id: 1, rhs: [precedence.symbol])
  item = Lrama::State::Item.new(rule, 1)
  state = Lrama::State.new(0, precedence.symbol, [item])
  reduce = Lrama::State::Action::Reduce.new(item)
  Lrama::State::ResolvedConflict.new(state, precedence.symbol, reduce, :reduce, true)
end

# Common contracts from pinned grammar/precedence.rb. Collection mutation and
# lazy-reader differences are tracked separately in the declaration audit.
describe Lrama::Grammar::Precedence do
  it "compares numeric precedence ranks" do
    low = declaration_precedence(1)
    same = declaration_precedence(1)
    high = declaration_precedence(2)
    (low <=> high).should eq(-1)
    (high <=> low).should eq(1)
    (low <=> same).should eq(0)
    low.should be < high
    high.should be > low
  end

  it "starts with no LALR or IELR usage" do
    precedence = declaration_precedence
    precedence.used_by_lalr?.should be_false
    precedence.used_by_ielr?.should be_false
    precedence.used_by?.should be_false
  end

  it "records repeated LALR uses in order without marking IELR" do
    precedence = declaration_precedence
    conflict = declaration_conflict(precedence)
    2.times { precedence.mark_used_by_lalr(conflict) }
    precedence.used_by_lalr.should eq([conflict, conflict])
    precedence.used_by_lalr?.should be_true
    precedence.used_by_ielr?.should be_false
    precedence.used_by?.should be_true
  end

  it "keeps LALR and IELR usage separate" do
    precedence = declaration_precedence
    conflict = declaration_conflict(precedence)
    precedence.mark_used_by_ielr(conflict)
    precedence.used_by_ielr.should eq([conflict])
    precedence.used_by_ielr?.should be_true
    precedence.used_by_lalr?.should be_false
    precedence.used_by?.should be_true
    precedence.mark_used_by_lalr(conflict)
    precedence.used_by_lalr.should eq([conflict])
    precedence.used_by_ielr.should eq([conflict])
  end
end
