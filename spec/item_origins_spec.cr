require "./spec_helper"
require "./support/item_origins"

describe "IELR predecessor origins" do
  it "visits converging origins once in existing depth-first order" do
    fixture = ItemOrigins::Fixture.new
    fixture.tail.predecessor_dependencies(fixture.target_goto).map(&.from_state.id).should eq([2, 1])
  end
end

describe "IELR origin cache lifetime and ordering" do
  it "reuses intermediate origins and cached result arrays across dependency queries" do
    fixture = ItemOrigins::Fixture.new
    cache = Lrama::State::ItemOriginsCache.new
    first = fixture.tail.item_origins(fixture.tail.kernels.first, cache)
    first.map { |state, item| [state.id, item.position] }.should eq([[2, 0], [1, 0]])
    counts = [fixture.left, fixture.right, fixture.tail].map(&.predecessor_queries)
    fixture.tail.item_origins(fixture.tail.kernels.first, cache).same?(first).should be_true
    fixture.tail.predecessor_dependencies(fixture.target_goto, cache).map(&.from_state.id).should eq([2, 1])
    [fixture.left, fixture.right, fixture.tail].map(&.predecessor_queries).should eq(counts)
    cache.size.should eq(5)
  end

  it "uses fresh origins for an independent query after predecessors change" do
    fixture = ItemOrigins::Fixture.new
    cache = Lrama::State::ItemOriginsCache.new
    fixture.tail.predecessor_dependencies(fixture.target_goto, cache)
    third = ItemOrigins::State.new(6, fixture.rule.rhs!.first, fixture.first.kernels)
    fixture.origin_goto(third)
    fixture.right.append_predecessor(third)
    fixture.tail.predecessor_dependencies(fixture.target_goto, cache).map(&.from_state.id).should eq([2, 1])
    fixture.tail.predecessor_dependencies(fixture.target_goto).map(&.from_state.id).should eq([6, 2, 1])
  end

  it "does not search predecessors for a position-zero kernel" do
    fixture = ItemOrigins::Fixture.new
    rule = fixture.rule.dup
    rule.rhs = [fixture.target_goto.next_sym]
    initial = ItemOrigins::State.new(0, fixture.rule.rhs!.first, [ItemOrigins::Item.new(rule, 0)])
    transition = Lrama::State::Action::Goto.new(initial, rule.rhs!.first, [] of ItemOrigins::Item, fixture.tail)
    initial.predecessor_dependencies(transition).should be_empty
    initial.predecessor_queries.should eq(0)
  end

  it "caches empty origins for an item without a matching predecessor" do
    fixture = ItemOrigins::Fixture.new
    isolated = ItemOrigins::State.new(9, fixture.rule.rhs!.first, fixture.tail.kernels)
    cache = Lrama::State::ItemOriginsCache.new
    isolated.item_origins(isolated.kernels.first, cache).should be_empty
    isolated.item_origins(isolated.kernels.first, cache).should be_empty
    isolated.predecessor_queries.should eq(1)
  end

  it "keeps distinct state objects with the same ID as separate cache keys and origins" do
    fixture = ItemOrigins::Fixture.new
    other = ItemOrigins::State.new(fixture.first.id, fixture.rule.rhs!.first, fixture.first.kernels)
    fixture.right.append_predecessor(other)
    cache = Lrama::State::ItemOriginsCache.new
    origins = fixture.tail.item_origins(fixture.tail.kernels.first, cache)
    origins.map { |state, _| state.object_id }.should eq([other.object_id, fixture.second.object_id, fixture.first.object_id])
    cache.has_key?(Lrama::State::ItemOriginKey.new(fixture.first, fixture.first.kernels.first)).should be_true
    cache.has_key?(Lrama::State::ItemOriginKey.new(other, other.kernels.first)).should be_true
    cache.size.should eq(6)
  end

  it "finds origins across 2000 dot positions without recursion" do
    fixture = ItemOrigins::Fixture.new
    rule = fixture.rule.dup
    rule.rhs = Array.new(2000, fixture.rule.rhs!.first)
    chain = Array.new(2001) do |position|
      ItemOrigins::State.new(position, rule.rhs!.first, [ItemOrigins::Item.new(rule, position)])
    end
    chain.each_cons_pair { |previous, following| following.append_predecessor(previous) }
    cache = Lrama::State::ItemOriginsCache.new
    origins = chain.last.item_origins(chain.last.kernels.first, cache)
    origins.should eq([{chain.first, chain.first.kernels.first}])
    cache.size.should eq(2001)
  end

  it "memoizes every shared layer of a converging predecessor graph" do
    fixture = ItemOrigins::Fixture.new
    rule = fixture.rule.dup
    rule.rhs = Array.new(21, fixture.rule.rhs!.first)
    layers = Array.new(21) do |position|
      Array.new(2) { |branch| ItemOrigins::State.new(position * 2 + branch, rule.rhs!.first, [ItemOrigins::Item.new(rule, position)]) }
    end
    layers.each_cons_pair do |previous, following|
      following.each { |state| previous.each { |predecessor| state.append_predecessor(predecessor) } }
    end
    cache = Lrama::State::ItemOriginsCache.new
    result = layers.last.last.item_origins(layers.last.last.kernels.first, cache)
    result.map { |state, _| state.id }.should eq([1, 0])
    cache.size.should eq(41)
    layers.flatten.sum(&.predecessor_queries).should be <= 78
  end

  it "skips terminal suffixes and nonmatching transition symbols" do
    fixture = ItemOrigins::Fixture.new
    fixture.left.predecessor_dependencies(fixture.target_goto).should be_empty
    terminal = Lrama::State::Action::Goto.new(fixture.tail, fixture.rule.rhs!.first, [] of ItemOrigins::Item, fixture.tail)
    fixture.tail.predecessor_dependencies(terminal).should be_empty
    fixture.left.predecessor_queries.should eq(0)
    fixture.tail.predecessor_queries.should eq(0)
  end
end

describe "IELR dependency construction cache scope" do
  it "shares origins within a relation pass and discards them between passes" do
    fixture = ItemOrigins::Fixture.new
    engine = ItemOrigins::Engine.new(fixture.grammar)
    engine.states.concat([fixture.first, fixture.second, fixture.left, fixture.right, fixture.tail])
    engine.dependencies[fixture.target_goto].map(&.from_state.id).should eq([2, 1])
    caches = [fixture.first, fixture.second, fixture.tail].map(&.dependency_caches.last)
    caches.each(&.same?(caches.first).should(be_true))
    third = ItemOrigins::State.new(6, fixture.rule.rhs!.first, fixture.first.kernels)
    fixture.origin_goto(third)
    fixture.right.append_predecessor(third)
    engine.states << third
    engine.dependencies[fixture.target_goto].map(&.from_state.id).should eq([6, 2, 1])
    fixture.tail.dependency_caches.last.same?(caches.first).should be_false
  end
end

describe "Nonterminal transition enumeration lifecycle" do
  it "memoizes state/action order and rebuilds an early empty cache after LR0 construction" do
    fixture = ItemOrigins::Fixture.new
    engine = ItemOrigins::Engine.new(fixture.grammar)
    empty = engine.gotos
    empty.should be_empty
    engine.compute
    expected = engine.states.flat_map(&.nterm_transitions)
    engine.gotos.map(&.object_id).should eq(expected.map(&.object_id))
    engine.gotos.same?(engine.gotos).should be_true
    engine.gotos.same?(empty).should be_false
  end

  it "rebuilds the enumeration after IELR splits redirect transitions" do
    entries = JSON.parse(File.read("spec/fixtures/annotation_paths/cases.json")).as_a
    source = entries.find { |entry| entry["name"].as_s == "fig5" } || raise "Missing Fig. 5 fixture"
    grammar, _ = ConflictCountCases.build(source["text"].as_s)
    engine = ItemOrigins::Engine.new(grammar)
    engine.compute
    before = engine.gotos
    count = engine.states.size
    engine.compute_ielr
    engine.states.size.should be > count
    engine.gotos.same?(before).should be_false
    engine.gotos.same?(engine.gotos).should be_true
    engine.gotos.map(&.object_id).should eq(engine.states.flat_map(&.nterm_transitions).map(&.object_id))
  end
end
