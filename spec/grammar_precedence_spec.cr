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
  symbol = precedence.symbol || raise "Expected a symbol in the conflict fixture"
  rule = Lrama::Grammar::Rule.new(id: 1, rhs: [symbol])
  item = Lrama::State::Item.new(rule, 1)
  state = Lrama::State.new(0, symbol, [item])
  reduce = Lrama::State::Action::Reduce.new(item)
  Lrama::State::ResolvedConflict.new(state, symbol, reduce, :reduce, true)
end

private def declaration_metadata(precedence : Lrama::Grammar::Precedence)
  {precedence.type, precedence.symbol, precedence.precedence, precedence.s_value, precedence.lineno}
end

# Old b5eba1e metadata compatibility plus unchanged usage contracts.
# Current 6e5d75d requires metadata keywords and has no s_value. Keep these
# assertions as regression evidence until the explicit contract migration.
describe Lrama::Grammar::Precedence do
  it "exposes writers for every metadata member" do
    precedence = declaration_precedence
    precedence.responds_to?(:type=).should be_true
    precedence.responds_to?(:symbol=).should be_true
    precedence.responds_to?(:precedence=).should be_true
    precedence.responds_to?(:s_value=).should be_true
    precedence.responds_to?(:lineno=).should be_true
  end

  it "leaves omitted and explicit nil metadata unset" do
    empty = Lrama::Grammar::Precedence.new
    explicit = Lrama::Grammar::Precedence.new(
      type: nil, symbol: nil, precedence: nil, s_value: nil, lineno: nil
    )
    [empty, explicit].each do |precedence|
      declaration_metadata(precedence).should eq({nil, nil, nil, nil, nil})
      precedence.used_by_lalr.should be_nil
      precedence.used_by_ielr.should be_nil
      precedence.used_by?.should be_false
    end
  end

  it "initializes individual keyword members without filling omitted fields" do
    symbol = declaration_precedence.symbol
    declaration_metadata(Lrama::Grammar::Precedence.new(type: :right)).should eq({:right, nil, nil, nil, nil})
    declaration_metadata(Lrama::Grammar::Precedence.new(symbol: symbol)).should eq({nil, symbol, nil, nil, nil})
    declaration_metadata(Lrama::Grammar::Precedence.new(precedence: 0)).should eq({nil, nil, 0, nil, nil})
    declaration_metadata(Lrama::Grammar::Precedence.new(s_value: "")).should eq({nil, nil, nil, "", nil})
    declaration_metadata(Lrama::Grammar::Precedence.new(lineno: 0)).should eq({nil, nil, nil, nil, 0})
  end

  it "accepts all metadata keywords and retains the existing positional API" do
    positional = declaration_precedence
    named = Lrama::Grammar::Precedence.new(
      type: :left, symbol: positional.symbol, precedence: 1, s_value: "PLUS", lineno: 1
    )
    declaration_metadata(named).should eq(declaration_metadata(positional))
  end

  it "shares member mutations and accepts resetting every field to nil" do
    precedence = declaration_precedence
    shared = precedence
    replacement = declaration_precedence(2).symbol
    shared.type = :right
    shared.symbol = replacement
    shared.precedence = -2
    shared.s_value = "MINUS"
    shared.lineno = 0
    declaration_metadata(precedence).should eq({:right, replacement, -2, "MINUS", 0})
    shared.type = nil
    shared.symbol = nil
    shared.precedence = nil
    shared.s_value = nil
    shared.lineno = nil
    declaration_metadata(precedence).should eq({nil, nil, nil, nil, nil})
  end

  it "preserves usage-list identity and contents when metadata changes" do
    precedence = declaration_precedence
    conflict = declaration_conflict(precedence)
    lalr = precedence.mark_used_by_lalr(conflict)
    ielr = precedence.mark_used_by_ielr(conflict)
    precedence.symbol = nil
    precedence.s_value = nil
    precedence.type = nil
    precedence.precedence = nil
    precedence.lineno = nil
    precedence.used_by_lalr.same?(lalr).should be_true
    precedence.used_by_ielr.same?(ielr).should be_true
    lalr.should eq([conflict])
    ielr.should eq([conflict])
    precedence.used_by_lalr_count.should eq(1)
    precedence.used_by_ielr_count.should eq(1)
    precedence.used_by?.should be_true
  end

  it "compares omitted ranks as equal and mixed omitted ranks as incomparable" do
    empty = Lrama::Grammar::Precedence.new
    other_empty = Lrama::Grammar::Precedence.new(type: :right)
    ranked = Lrama::Grammar::Precedence.new(precedence: 1)
    (empty <=> other_empty).should eq(0)
    empty.should eq(other_empty)
    (empty <= other_empty).should be_true
    (empty >= other_empty).should be_true
    (empty < other_empty).should be_false
    (empty > other_empty).should be_false
    (empty <=> ranked).should be_nil
    (ranked <=> empty).should be_nil
    empty.should_not eq(ranked)
    ranked.should_not eq(empty)
  end

  it "raises for every ordering operator when only one rank is omitted" do
    empty = Lrama::Grammar::Precedence.new
    ranked = Lrama::Grammar::Precedence.new(precedence: 1)
    comparisons = [
      ->(left : Lrama::Grammar::Precedence, right : Lrama::Grammar::Precedence) { left < right },
      ->(left : Lrama::Grammar::Precedence, right : Lrama::Grammar::Precedence) { left <= right },
      ->(left : Lrama::Grammar::Precedence, right : Lrama::Grammar::Precedence) { left > right },
      ->(left : Lrama::Grammar::Precedence, right : Lrama::Grammar::Precedence) { left >= right },
    ]
    comparisons.each do |comparison|
      expect_raises(ArgumentError) { comparison.call(empty, ranked) }
      expect_raises(ArgumentError) { comparison.call(ranked, empty) }
    end
  end

  it "uses current ranks for comparison and ignores unrelated metadata" do
    left = Lrama::Grammar::Precedence.new(precedence: 1, type: :left)
    right = Lrama::Grammar::Precedence.new(precedence: 1, type: :right, s_value: "TIMES")
    left.should eq(right)
    left.precedence = 2
    (left <=> right).should eq(1)
    (left > right).should be_true
    right.precedence = 3
    (left <=> right).should eq(-1)
    (left < right).should be_true
    right.precedence = nil
    (left <=> right).should be_nil
    left.should_not eq(right)
    left.precedence = nil
    left.should eq(right)
  end

  it "detects duplicate omitted names like Ruby's nil hash key" do
    grammar = Lrama::Grammar.new
    grammar.precedences << Lrama::Grammar::Precedence.new
    grammar.validate_duplicated_precedence!
    grammar.precedences << Lrama::Grammar::Precedence.new
    expect_raises(Exception, "% redeclaration for  (line: ) previous declaration was % (line: )") do
      grammar.validate_duplicated_precedence!
    end
  end

  it "requires a symbol when preparing an incomplete grammar declaration" do
    text = "%token NUM\n%%\nexpr: NUM ;\n%%\n"
    file = Lrama::Lexer::GrammarFile.new("precedence.y", text)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
    grammar.precedences << Lrama::Grammar::Precedence.new(precedence: 1)
    expect_raises(Exception, "Precedence symbol not initialized") { grammar.prepare }
  end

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
    precedence.used_by_lalr.should be_nil
    precedence.used_by_ielr.should be_nil
    precedence.used_by_lalr_count.should eq(0)
    precedence.used_by_ielr_count.should eq(0)
    precedence.used_by_lalr?.should be_false
    precedence.used_by_ielr?.should be_false
    precedence.used_by?.should be_false
  end

  it "records repeated LALR uses in order without marking IELR" do
    precedence = declaration_precedence
    conflict = declaration_conflict(precedence)
    other = declaration_conflict(precedence)
    uses = precedence.mark_used_by_lalr(conflict)
    uses.same?(precedence.used_by_lalr).should be_true
    precedence.used_by_ielr.should be_nil
    precedence.mark_used_by_lalr(other).same?(uses).should be_true
    precedence.mark_used_by_lalr(conflict).same?(uses).should be_true
    precedence.used_by_lalr.should eq([conflict, other, conflict])
    precedence.used_by_lalr?.should be_true
    precedence.used_by_ielr?.should be_false
    precedence.used_by?.should be_true
  end

  it "keeps LALR and IELR usage separate" do
    precedence = declaration_precedence
    conflict = declaration_conflict(precedence)
    uses = precedence.mark_used_by_ielr(conflict)
    uses.same?(precedence.used_by_ielr).should be_true
    precedence.used_by_lalr.should be_nil
    precedence.used_by_ielr.should eq([conflict])
    precedence.used_by_ielr?.should be_true
    precedence.used_by_lalr?.should be_false
    precedence.used_by?.should be_true
    precedence.mark_used_by_lalr(conflict)
    precedence.used_by_lalr.should eq([conflict])
    precedence.used_by_ielr.should eq([conflict])
  end

  it "reflects direct mutation of both exposed usage lists" do
    precedence = declaration_precedence
    conflict = declaration_conflict(precedence)
    lalr = precedence.mark_used_by_lalr(conflict)
    ielr = precedence.mark_used_by_ielr(conflict)
    precedence.mark_used_by_ielr(conflict).same?(ielr).should be_true
    ielr.should eq([conflict, conflict])

    lalr.clear
    precedence.used_by_lalr?.should be_false
    precedence.used_by_lalr_count.should eq(0)
    precedence.used_by_ielr_count.should eq(2)
    precedence.used_by?.should be_true
    ielr.clear
    precedence.used_by_ielr?.should be_false
    precedence.used_by_ielr_count.should eq(0)
    precedence.used_by?.should be_false

    lalr << conflict
    precedence.used_by_lalr?.should be_true
    precedence.used_by_lalr_count.should eq(1)
    precedence.used_by?.should be_true
    lalr.pop.same?(conflict).should be_true
    precedence.used_by?.should be_false
    ielr << conflict
    precedence.used_by_ielr?.should be_true
    precedence.used_by_ielr_count.should eq(1)
    precedence.used_by?.should be_true
    ielr.pop.same?(conflict).should be_true
    precedence.used_by?.should be_false
    precedence.used_by_lalr.same?(lalr).should be_true
    precedence.used_by_ielr.same?(ielr).should be_true
  end
end
