require "./spec_helper"

class Lrama::Grammar
  def spec_sort_precedence
    sort_precedence
  end
end

private def normalization_with_numbers(numbers : Array(Int32?))
  grammar = Lrama::Grammar.new
  numbers.each_with_index do |number, index|
    symbol = Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: "S#{index}", kind: :ident), term: true)
    symbol.number = number if number
    grammar.precedences << Lrama::Grammar::Precedence.new(type: :left, symbol: symbol, precedence: index, lineno: index + 1)
  end
  grammar
end

describe "Precedence normalization" do
  it "sorts by symbol number, retaining collection and element identity across ties" do
    grammar = normalization_with_numbers([5, 3, 5, 3] of Int32?)
    collection = grammar.precedences
    original = collection.dup
    grammar.spec_sort_precedence.same?(collection).should be_true
    collection.map(&.precedence).should eq([1, 3, 0, 2])
    collection.first.same?(original[1]).should be_true
    collection.last.same?(original[2]).should be_true
  end

  [[nil, 3], [3, nil], [0, nil]].each do |numbers|
    it "rejects incomparable symbol-number keys without reordering: #{numbers.inspect}" do
      grammar = normalization_with_numbers(numbers)
      original = grammar.precedences.dup
      expect_raises(ArgumentError, "Precedence symbol numbers are not comparable") { grammar.spec_sort_precedence }
      grammar.precedences.map(&.precedence).should eq(original.map(&.precedence))
      grammar.precedences.zip(original).each { |left, right| left.same?(right).should be_true }
    end
  end

  it "accepts a singleton nil key and multiple nil keys, as Ruby does" do
    [[nil] of Int32?, [nil, nil] of Int32?].each do |numbers|
      grammar = normalization_with_numbers(numbers)
      original = grammar.precedences.dup
      grammar.spec_sort_precedence.should eq(original)
    end
  end

  it "sorts parsed declarations by assigned symbol order instead of rank" do
    text = "%token B A\n%left A\n%right B\n%%\nstart: A B;\n"
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("normalization.y", text))).parse
    collection = grammar.precedences
    collection.map(&.precedence).should eq([0, 1])
    grammar.prepare
    grammar.precedences.same?(collection).should be_true
    collection.map(&.precedence).should eq([1, 0])
    collection.map { |prec| prec.symbol.try(&.name) }.should eq(["B", "A"])
  end

  it "retains the explicit native mutable Array contract after prepare" do
    text = "%left A\n%%\nstart: A;\n"
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("normalization.y", text))).parse
    collection = grammar.precedences
    grammar.prepare
    first = collection.first
    symbol = first.symbol || raise "Expected fixture symbol"
    first.precedence = 7
    grammar.add_right(symbol, 8, 20)
    grammar.precedences.same?(collection).should be_true
    collection.size.should eq(2)
    first.precedence.should eq(7)
    symbol.precedence.same?(collection.last).should be_true
  end
end
