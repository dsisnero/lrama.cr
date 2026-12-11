require "../../spec/support/state_materialization"

JSON.parse(File.read("spec/fixtures/state_transitions/cases.json")).as_a.each do |entry|
  _, states = ConflictCountCases.build(entry["text"].as_s, entry["mode"].as_s)
  2.times do |pass|
    puts [entry["name"].as_s, pass,
          states.direct_read_sets.map { |key, value| [key.from_state.id, key.next_sym.number, value.map(&.number)] },
          states.read_sets.map { |key, value| [key.from_state.id, key.next_sym.number, value.map(&.number)] },
          states.follow_sets.map { |key, value| [key.from_state.id, key.next_sym.number, value.map(&.number)] },
          states.la.map { |state, rules| [state, rules.map { |rule, value| [rule, value.map(&.number)] }] },
          states.states.map { |state|
            [state.id, state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead.try(&.map(&.number))] },
             state.nterm_transitions.map { |key| [key.next_sym.number, state.always_follows[key]?.try(&.map(&.number))] },
             state.nterm_transitions.map { |key| [key.next_sym.number, state.goto_follows[key]?.try(&.map(&.number))] }]
          }].to_json
    states.rebuild_lookaheads_for_spec if pass == 0
  end
end
