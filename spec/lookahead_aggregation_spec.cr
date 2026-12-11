require "./spec_helper"
require "./support/lookahead_aggregation"

JSON.parse(File.read("spec/fixtures/lookahead_aggregation/cases.json")).as_a.each do |entry|
  mode = entry.as_s
  it "aggregates LALR lookbacks with #{mode} while preserving inputs and reduction identity" do
    fixture = LookaheadAggregation::Fixture.new(mode)
    engine = fixture.engine
    before = fixture.follows.transform_values(&.dup)
    ids = fixture.follows.transform_values(&.object_id)
    reductions = fixture.state.reduces.dup
    engine.aggregate
    engine.aggregate if mode == "repeat"
    expected_ids = case mode
                   when "union", "seed" then [7, 41]
                   when "repeat"        then [7, 41, 7, 41]
                   when "shift", "many" then [7]
                   else                      [] of Int32
                   end
    fixture.state.assignments.map(&.[0]).should eq(expected_ids)
    engine.materializations.size.should eq(expected_ids.size)
    fixture.follows.should eq(before)
    fixture.follows.transform_values(&.object_id).should eq(ids)
    fixture.state.reduces.zip(reductions).each { |actual, original| actual.same?(original).should be_true }
    if mode.in?("empty", "missing")
      engine.raw_la.should be_empty
    else
      positions = [fixture.tokens[0], fixture.tokens[2]].map { |term| term.number || raise "Missing number" }
      positions = fixture.tokens.map { |term| term.number || raise "Missing number" } if mode == "seed"
      engine.raw_la.first[1].first.should eq({7, positions})
    end
  end
end
