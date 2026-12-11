require "../../spec/support/lookahead_aggregation"

JSON.parse(File.read("spec/fixtures/lookahead_aggregation/cases.json")).as_a.each do |entry|
  fixture = LookaheadAggregation::Fixture.new(entry.as_s)
  before = fixture.follows.transform_values(&.dup)
  fixture.engine.aggregate
  fixture.engine.aggregate if entry.as_s == "repeat"
  puts [entry.as_s, fixture.snapshot, fixture.follows == before].to_json
end

cases = JSON.parse(File.read("spec/fixtures/state_transitions/cases.json")).as_a + JSON.parse(File.read("spec/fixtures/annotation_paths/cases.json")).as_a
cases.each do |entry|
  ["lalr", "ielr"].each do |mode|
    _, engine = ConflictCountCases.build(entry["text"].as_s, mode)
    puts ["graph", entry["name"].as_s, mode, engine.sr_conflicts_count, engine.rr_conflicts_count,
          engine.la.map { |state, rules| [state, rules.map { |rule, terms| [rule, terms.map(&.number)] }] },
          engine.states.map { |state|
            [state.id, state.transitions.map { |step| [step.next_sym.number, step.to_state.id] },
             state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead.try(&.map(&.number)), reduce.selected_look_ahead.map(&.number)] }]
          }].to_json
  end
end
