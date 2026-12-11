require "./spec_helper"
require "./support/read_follow_sets"

describe "LALR read/follow phases" do
  it "retains EOF and legitimately shares Set values across passes without edges" do
    grammar, engine = ReadFollowSets.build("%%\nstart: 'a';\n")
    engine.direct_phase
    goto = engine.gotos.first
    engine.direct_bitmaps[goto].should eq(Set{grammar.eof_symbol!.number || raise "Missing EOF number"})
    engine.reads_relation.should be_empty
    engine.read_phase
    engine.includes_phase
    engine.includes_relation.should be_empty
    engine.follow_phase
    engine.read_bitmaps[goto].same?(engine.direct_bitmaps[goto]).should be_true
    engine.follow_bitmaps[goto].same?(engine.read_bitmaps[goto]).should be_true
  end

  it "propagates cycles in both passes without changing input Set contents or identity" do
    _, engine = ReadFollowSets.build("%%\nstart: left right;\nleft: 'a';\nright: 'b';\n")
    nodes = engine.gotos
    nodes.size.should eq(3)
    direct = {nodes[0] => Set{0}, nodes[1] => Set{65}, nodes[2] => Set{130}}
    engine.configure(direct, {nodes[0] => [nodes[1]], nodes[1] => [nodes[0]]}, {nodes[0] => [nodes[2]], nodes[2] => [nodes[0]]})
    before = direct.transform_values(&.dup)
    ids = direct.transform_values(&.object_id)
    engine.read_phase
    reads = engine.read_bitmaps
    reads.should eq({nodes[0] => Set{0, 65}, nodes[1] => Set{0, 65}, nodes[2] => Set{130}})
    reads[nodes[0]].same?(reads[nodes[1]]).should be_true
    reads[nodes[2]].same?(direct[nodes[2]]).should be_true
    read_values = reads.transform_values(&.dup)
    read_ids = reads.transform_values(&.object_id)
    engine.follow_phase
    engine.follow_bitmaps.should eq({nodes[0] => Set{0, 65, 130}, nodes[1] => Set{0, 65}, nodes[2] => Set{0, 65, 130}})
    engine.follow_bitmaps[nodes[1]].same?(reads[nodes[1]]).should be_true
    direct.should eq(before)
    direct.transform_values(&.object_id).should eq(ids)
    reads.should eq(read_values)
    reads.transform_values(&.object_id).should eq(read_ids)
  end

  it "rebuilds every phase and keeps returned symbol arrays independent of bitmap storage" do
    text = JSON.parse(File.read("spec/fixtures/read_follow_sets/cases.json")).as_a.first["text"].as_s
    _, engine = ReadFollowSets.build(text)
    snapshots = Array.new(2) do
      engine.reset_phases
      engine.direct_phase
      engine.read_phase
      engine.includes_phase
      engine.follow_phase
      {ReadFollowSets.rows(engine.direct_bitmaps), ReadFollowSets.rows(engine.read_bitmaps), ReadFollowSets.rows(engine.follow_bitmaps)}
    end
    snapshots.first.should eq(snapshots.last)
    engine.direct_read_sets.each_value(&.clear)
    engine.read_sets.each_value(&.clear)
    engine.follow_sets.each_value(&.clear)
    {ReadFollowSets.rows(engine.direct_bitmaps), ReadFollowSets.rows(engine.read_bitmaps), ReadFollowSets.rows(engine.follow_bitmaps)}.should eq(snapshots.first)
  end

  it "handles all phases on an empty graph" do
    grammar, _ = ReadFollowSets.build("%%\nstart: 'a';\n")
    engine = ReadFollowSets::Engine.new(grammar)
    engine.direct_phase
    engine.read_phase
    engine.includes_phase
    engine.follow_phase
    [engine.direct_bitmaps, engine.read_bitmaps, engine.follow_bitmaps].each(&.should(be_empty))
    engine.reads_relation.should be_empty
  end
end

["read", "follow"].each do |phase|
  [false, true].each do |edge|
    it "retains the native empty fallback for a missing #{phase} base with edge=#{edge}" do
      _, engine = ReadFollowSets.build("%%\nstart: left right;\nleft: 'a';\nright: 'b';\n")
      result = engine.missing_base(phase, edge)
      engine.gotos.map { |goto| Lrama::Bitmap.to_array(result[goto]) }.should eq([[0], [0], [] of Int32])
    end
  end
end
