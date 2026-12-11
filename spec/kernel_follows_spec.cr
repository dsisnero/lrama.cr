require "./spec_helper"
require "./support/kernel_follows"

describe "IELR kernel-follow membership" do
  it "keeps all 132 value keys and false entries for equal-looking Rules with different IDs" do
    _, engine = KernelFollows.build(KernelFollows.high_text)
    state = engine.states.first.term_transitions.first.to_state
    state.kernels.size.should eq(132)
    state.kernels[0].rule.should eq(state.kernels[2].rule)
    state.kernels[0].rule_id.should_not eq(state.kernels[2].rule_id)
    goto = state.nterm_transitions.find { |entry| entry.next_sym.name == "target" } || raise "Missing target goto"
    base = engine.base_bitmaps
    Lrama::Bitmap.to_array(base[goto]).should eq((0...132).step(2).to_a)
    engine.compute_membership
    values = state.follow_kernel_items[goto]
    values.size.should eq(132)
    state.kernels.each_with_index do |item, index|
      values[item].should eq(index.even?)
      values[Lrama::State::Item.new(item.rule, item.position)].should eq(index.even?)
    end
    engine.inputs_unchanged?.should be_true
  end

  it "propagates membership through an internal nullable cycle without mutating base Sets" do
    text = JSON.parse(File.read("spec/fixtures/kernel_follows/cases.json")).as_a.first["text"].as_s
    _, engine = KernelFollows.build(text)
    state = engine.states.first.term_transitions.first.to_state
    gotos = state.nterm_transitions
    gotos.map(&.next_sym.name).should eq(["left", "right"])
    relation = engine.internal_relation
    relation[gotos[0]].should eq([gotos[1]])
    relation[gotos[1]].should eq([gotos[0]])
    engine.compute_membership
    gotos.each { |goto| state.follow_kernel_items[goto].values.should eq([true]) }
    engine.inputs_unchanged?.should be_true
  end

  it "reconstructs independent membership maps after callers change boolean values" do
    _, engine = KernelFollows.build(KernelFollows.high_text)
    engine.compute_membership
    before = KernelFollows.memberships(engine)
    old = engine.gotos.map { |goto| goto.from_state.follow_kernel_items[goto] }
    old.each { |values| values.keys.each { |item| values[item] = false } }
    engine.compute_membership
    KernelFollows.memberships(engine).should eq(before)
    engine.gotos.zip(old).each { |goto, values| goto.from_state.follow_kernel_items[goto].same?(values).should be_false }
  end

  it "handles an empty goto graph" do
    grammar, _ = KernelFollows.build("%%\nstart: 'a';\n")
    engine = KernelFollows::Engine.new(grammar)
    engine.base_bitmaps.should be_empty
    engine.internal_relation.should be_empty
    engine.compute_membership
    KernelFollows.memberships(engine).should be_empty
    engine.inputs_unchanged?.should be_true
  end
end

[false, true].each do |empty|
  it "selects nullable successors in transition order and caches the result with empty=#{empty}" do
    grammar, _ = KernelFollows.build("%%\nstart: first middle last;\nfirst: %empty;\nmiddle: 'm';\nlast: %empty;\n")
    origin = Lrama::State.new(100, grammar.symbols.first, [] of Lrama::State::Item)
    target = KernelFollows::CountingTarget.new(101, grammar.symbols.first, [] of Lrama::State::Item)
    names = empty ? %w[middle] : %w[last middle first]
    symbols = names.map { |name| grammar.find_symbol_by_s_value!(name) }
    target._transitions = symbols.map { |symbol| {symbol, [] of Lrama::State::Item} }
    target.set_items_to_state([] of Lrama::State::Item, target)
    goto = Lrama::State::Action::Goto.new(origin, symbols.first, [] of Lrama::State::Item, target)
    result = origin.successor_dependencies(goto)
    result.map(&.next_sym.name).should eq(empty ? [] of String : %w[last first])
    origin.successor_dependencies(goto).same?(result).should be_true
    target.queries.should eq(1)
  end
end
