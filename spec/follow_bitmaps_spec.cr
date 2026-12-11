require "./spec_helper"
require "./support/follow_bitmaps"

# The second follow pass can reuse its input Sets because Digraph unions replace
# result values. Component members may share results; neither pass mutates bases.
describe "Two-pass follow bitmap ownership" do
  it "preserves base contents and identity through cycles, empty sets and shared dependencies" do
    nodes = [0, 1, 2, 3, 4]
    first_relation = {0 => [1], 1 => [0], 2 => [1], 3 => [4]}
    base = {0 => Set{0}, 1 => Set{130}, 2 => Set{64}, 3 => Set(Int32).new, 4 => Set(Int32).new}
    original = base.transform_values(&.dup)
    ids = base.transform_values(&.object_id)
    first = Lrama::Digraph(Int32, Set(Int32)).new(nodes, first_relation, base).compute
    first.should eq({0 => Set{0, 130}, 1 => Set{0, 130}, 2 => Set{0, 64, 130}, 3 => Set(Int32).new, 4 => Set(Int32).new})
    first[0].same?(first[1]).should be_true
    snapshot = first.transform_values(&.dup)
    first_ids = first.transform_values(&.object_id)
    second_relation = {0 => [2], 2 => [0], 3 => [2]}
    second = Lrama::Digraph(Int32, Set(Int32)).new(nodes, second_relation, first).compute
    second.should eq({0 => Set{0, 64, 130}, 1 => Set{0, 130}, 2 => Set{0, 64, 130}, 3 => Set{0, 64, 130}, 4 => Set(Int32).new})
    base.should eq(original)
    base.transform_values(&.object_id).should eq(ids)
    first.should eq(snapshot)
    first.transform_values(&.object_id).should eq(first_ids)
  end
end

describe "Direct IELR follow bitmap flow" do
  it "passes the exact first-pass map through compute_ielr" do
    _, engine = FollowBitmapCases.build("%%\nstart: 'a' first 'd' | 'b' first 'e' | 'a' second 'e' | 'b' second 'd';\nfirst: 'c';\nsecond: 'c';\n")
    engine.compute_ielr
    engine.follow_input_reused?.should be_true
    engine.rr_conflicts_count.should eq(0)
  end

  it "propagates the supplied map without reconstructing from mutated symbol arrays" do
    _, engine = FollowBitmapCases.build("%%\nstart: 'a' first 'd' | 'b' first 'e' | 'a' second 'e' | 'b' second 'd';\nfirst: 'c';\nsecond: 'c';\n")
    bitmaps = engine.prepare_follow_bitmaps
    snapshot = bitmaps.transform_values(&.dup)
    ids = bitmaps.transform_values(&.object_id)
    bitmaps.should_not be_empty
    bitmaps.each_key { |goto| goto.from_state.always_follows[goto].clear }
    engine.propagate_follow_bitmaps(bitmaps)
    bitmaps.should eq(snapshot)
    bitmaps.transform_values(&.object_id).should eq(ids)
    bitmaps.each do |goto, bitmap|
      positions = goto.from_state.goto_follows[goto].map { |term| term.number || raise "Missing number" }
      (bitmap - positions.to_set).should be_empty
    end
  end

  it "keeps materialized metadata independent of changes to the returned bitmap map" do
    _, engine = FollowBitmapCases.build("%%\nstart: optional 'a';\noptional: %empty | 'b';\n")
    bitmaps = engine.prepare_follow_bitmaps
    always = bitmaps.keys.to_h { |goto| {goto, goto.from_state.always_follows[goto].dup} }
    engine.propagate_follow_bitmaps(bitmaps)
    follows = bitmaps.keys.to_h { |goto| {goto, goto.from_state.goto_follows[goto].dup} }
    bitmaps.each_value(&.clear)
    bitmaps.clear
    always.each { |goto, terms| goto.from_state.always_follows[goto].should eq(terms) }
    follows.each { |goto, terms| goto.from_state.goto_follows[goto].should eq(terms) }
  end

  it "handles follow construction with no nonterminal transitions" do
    grammar, _ = FollowBitmapCases.build("%%\nstart: 'a';\n")
    engine = FollowBitmapCases::Engine.new(grammar)
    bitmaps = engine.prepare_follow_bitmaps
    bitmaps.should be_empty
    engine.propagate_follow_bitmaps(bitmaps)
    engine.states.should be_empty
  end
end
