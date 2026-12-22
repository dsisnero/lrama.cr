require "./spec_helper"
require "./support/conflict_counts"

describe "State Item value contract" do
  it "uses rule ID and position consistently in direct hashes, Hash, Set and nested keys" do
    grammar, _ = ConflictCountCases.build("%%\nstart: 'a' | 'b';\n")
    first = Lrama::State::Item.new(grammar.rules[1], 0)
    other_rule = grammar.rules[2].dup
    other_rule.id = first.rule_id
    other = Lrama::State::Item.new(other_rule, 0)
    first.should eq(other)
    first.hash.should eq(other.hash)
    {first => "found"}[other]?.should eq("found")
    Set{first, other}.size.should eq(1)
    [first].hash.should eq([other].hash)
    nested = (0...20).to_h { |position| {[Lrama::State::Item.new(first.rule, position)], position} }
    nested[[other]]?.should eq(0)
  end

  it "retains rule-ID equality across grammars and distinguishes differently numbered equal Rules" do
    grammar, _ = ConflictCountCases.build("%%\nstart: 'a';\n")
    other_grammar, _ = ConflictCountCases.build("%%\nstart: 'b';\n")
    first = Lrama::State::Item.new(grammar.rules.last, 0)
    other = Lrama::State::Item.new(other_grammar.rules.last, 0)
    first.should eq(other)
    {first => true}[other]?.should be_true
    equal_rule = grammar.rules.last.dup
    equal_rule.id = 99
    equal_rule.should eq(grammar.rules.last)
    first.should_not eq(Lrama::State::Item.new(equal_rule, 0))
    first.predecessor_item_of?(Lrama::State::Item.new(equal_rule, 1)).should be_false
  end

  it "returns empty native transition tails at completed and empty rules" do
    grammar, _ = ConflictCountCases.build("%%\nstart: optional 'a';\noptional: %empty;\n")
    grammar.rules.each do |rule|
      item = Lrama::State::Item.new(rule, rule.rhs!.size)
      item.symbols_after_dot.should be_empty
      item.symbols_after_transition.should be_empty
    end
  end

  it "progresses as values while preserving Rule and Symbol objects" do
    grammar, _ = ConflictCountCases.build("%%\nstart: 'a' 'b';\n")
    rule = grammar.rules.last
    initial = Lrama::State::Item.new(rule, 0)
    next_item = initial.new_by_next_position
    next_item.should eq(initial.new_by_next_position)
    next_item.rule.same?(rule).should be_true
    next_item.previous_sym.should eq(rule.rhs!.first)
    if token = next_item.next_sym
      token.same?(rule.rhs!.last).should be_true
    else
      fail "Missing next symbol"
    end
    initial.predecessor_item_of?(next_item).should be_true
    tail = initial.symbols_after_dot
    tail.clear
    initial.symbols_after_dot.should eq(rule.rhs)
  end
end
