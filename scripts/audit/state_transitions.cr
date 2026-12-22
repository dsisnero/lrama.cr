require "../../spec/support/conflict_counts"

TRANSITION_FIXTURES = JSON.parse(File.read("spec/fixtures/state_transitions/cases.json")).as_a

def build_transition_states(name : String)
  entry = TRANSITION_FIXTURES.find { |value| value["name"].as_s == name } || raise "Missing transition fixture"
  ConflictCountCases.build(entry["text"].as_s, entry["mode"].as_s)
end

def transition_rows(state)
  state.transitions.map { |entry| [entry.next_sym.name, entry.next_sym.number, entry.is_a?(Lrama::State::Action::Shift) ? "shift" : "goto", entry.to_state.id] }
end

def goto_key(entry)
  [entry.from_state.id, entry.next_sym.name]
end

TRANSITION_FIXTURES.each do |entry|
  _, states = build_transition_states(entry["name"].as_s)
  puts ["graph", entry["name"].as_s, states.states.map { |state| [state.id, transition_rows(state), state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead.try(&.map(&.name))] }] },
        states.includes_relation.map { |key, values| [goto_key(key), values.map { |value| goto_key(value) }] },
        states.lookback_relation.map { |state, rules| [state, rules.map { |rule, values| [rule, values.map { |value| goto_key(value) }] }] },
        states.read_sets.map { |key, values| [goto_key(key), values.map(&.number)] },
        states.follow_sets.map { |key, values| [goto_key(key), values.map(&.number)] }].to_json
end

grammar, states = build_transition_states("overlap")
initial = states.states.first
terminal = grammar.find_symbol_by_s_value!("A")
nonterminal = grammar.find_symbol_by_s_value!("start")
index = initial.transitions_by_symbol_number
shift = index[terminal.number]
goto = index[nonterminal.number]
cached = index.same?(initial.transitions_by_symbol_number)
replacement = Lrama::State.new(states.states_count, nonterminal, goto.to_state.kernels)
initial.term_transitions
initial.nterm_transitions
initial.update_transition(goto, replacement)
updated = initial.transitions_by_symbol_number
proxy = Lrama::Grammar::Symbol.new(Lrama::Grammar::Symbol::Id.new(name: "proxy", kind: :ident), term: true, number: nonterminal.number)
puts ["index", terminal.token_id == nonterminal.token_id, cached, updated.same?(index), updated[terminal.number].same?(shift), updated[nonterminal.number].same?(goto), initial.transition(proxy).same?(replacement), transition_rows(initial)].to_json

_, states = build_transition_states("visit")
current = states.states.first.term_transitions.first.to_state
first = current.transitions.first
replacement = Lrama::State.new(states.states_count, first.next_sym, first.to_state.kernels)
visited = [] of String
current.transitions.each do |transition|
  visited << transition.next_sym.name
  current.update_transition(transition, replacement) if transition.same?(first)
end
puts ["visit", visited, transition_rows(current)].to_json

grammar, states = build_transition_states("stale")
current = states.states.first
transition = current.nterm_transitions.first
kernels = {current.kernels.first => true}
token = grammar.rules.last.rhs!.first
current.follow_kernel_items[transition] = kernels
current.always_follows[transition] = [token]
2.times do |pass|
  replacement = Lrama::State.new(states.states_count + pass, transition.next_sym, transition.to_state.kernels)
  current.update_transition(transition, replacement)
  live = current.transitions_by_symbol_number[transition.next_sym.number].as(Lrama::State::Action::Goto)
  puts ["stale", pass, transition_rows(current), current.follow_kernel_items[live].same?(kernels), current.always_follows[live].map(&.number), current.follow_kernel_items.keys.map { |key| [key.next_sym.name, key.to_state.id] }].to_json
end

grammar, _ = build_transition_states("visit")
rule = grammar.rules.last
item = Lrama::State::Item.new(rule, 0)
equivalent = rule.dup
equivalent.id = (rule.id || raise "Missing rule ID") + 100
different = rule.dup
different.rhs = rule.rhs!.reverse
origin = Lrama::State.new(0, rule.rhs!.first, [item, Lrama::State::Item.new(equivalent, 0), Lrama::State::Item.new(different, 0)])
successor = Lrama::State.new(1, rule.rhs!.first, [] of Lrama::State::Item)
successor.append_predecessor(origin)
matching = successor.predecessors_with_item(item.new_by_next_position).map { |state, entry| [state.id, entry.rule.id, entry.position] }
origin.closure = [item.new_by_next_position]
warmed = origin.items_for_rule(rule, 1).map { |entry| [entry.rule.id, entry.position] }
origin.closure = [] of Lrama::State::Item
puts ["items", matching, warmed, origin.items_for_rule(rule, 1).map { |entry| [entry.rule.id, entry.position] }].to_json

_, states = build_transition_states("internal")
initial = states.states.first
target = initial.nterm_transitions.find { |entry| entry.next_sym.name == "target" } || raise "Missing target goto"
closure = initial.closure
before = initial.internal_dependencies(target).map { |entry| goto_key(entry) }
initial.closure = [] of Lrama::State::Item
empty = initial.internal_dependencies(target).map { |entry| goto_key(entry) }
initial.closure = closure
puts ["closure", before, empty, initial.internal_dependencies(target).map { |entry| goto_key(entry) }].to_json

receiver = Lrama::State.new(0, rule.rhs!.first, [] of Lrama::State::Item)
first = Lrama::State.new(1, rule.rhs!.first, [] of Lrama::State::Item)
second = Lrama::State.new(1, rule.rhs!.first, [] of Lrama::State::Item)
[first, second, first, second].each { |entry| receiver.append_predecessor(entry) }
puts ["predecessors", receiver.predecessors.map { |entry| [entry.same?(first), entry.same?(second)] }].to_json
