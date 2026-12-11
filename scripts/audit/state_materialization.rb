require "json"
require_relative "../../lrama/lib/lrama"

JSON.parse(File.read("spec/fixtures/state_transitions/cases.json")).each do |entry|
  grammar = Lrama::Parser.new("%define lr.type #{entry['mode']}\n#{entry['text']}", "materialization.y").parse
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
  states.compute
  states.compute_ielr if entry["mode"] == "ielr"
  2.times do |pass|
    puts [entry["name"], pass,
          states.direct_read_sets.map { |key, value| [key.from_state.id, key.next_sym.number, value.map(&:number)] },
          states.read_sets.map { |key, value| [key.from_state.id, key.next_sym.number, value.map(&:number)] },
          states.follow_sets.map { |key, value| [key.from_state.id, key.next_sym.number, value.map(&:number)] },
          states.la.map { |state, rules| [state, rules.map { |rule, value| [rule, value.map(&:number)] }] },
          states.states.map do |state|
            [state.id, state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead&.map(&:number)] },
             state.nterm_transitions.map { |key| [key.next_sym.number, state.always_follows[key]&.then { |value| Lrama::Bitmap.to_array(value) }] },
             state.nterm_transitions.map { |key| [key.next_sym.number, state.goto_follows[key]&.then { |value| Lrama::Bitmap.to_array(value) }] }]
          end].to_json
    if pass == 0
      states.send(:clear_look_ahead_sets)
      states.send(:compute_look_ahead_sets)
    end
  end
end
