require "json"
require_relative "../../lrama/lib/lrama"

FIXTURES = JSON.parse(File.read("spec/fixtures/state_transitions/cases.json"))
def build_transition_states(name)
  entry = FIXTURES.find { |value| value["name"] == name }
  grammar = Lrama::Parser.new("%define lr.type #{entry['mode']}\n#{entry['text']}", "transitions.y").parse
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
  states.compute
  states.compute_ielr if entry["mode"] == "ielr"
  [grammar, states]
end

def transition_rows(state)
  state.transitions.map { |entry| [entry.next_sym.name, entry.next_sym.number, entry.is_a?(Lrama::State::Action::Shift) ? "shift" : "goto", entry.to_state.id] }
end

def goto_key(entry)
  [entry.from_state.id, entry.next_sym.name]
end

FIXTURES.each do |entry|
  grammar, states = build_transition_states(entry["name"])
  puts ["graph", entry["name"], states.states.map { |state| [state.id, transition_rows(state), state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead&.map(&:name)] }] },
        states.includes_relation.map { |key, values| [goto_key(key), values.map { |value| goto_key(value) }] },
        states.lookback_relation.map { |state, rules| [state, rules.map { |rule, values| [rule, values.map { |value| goto_key(value) }] }] },
        states.read_sets.map { |key, values| [goto_key(key), values.map(&:number)] },
        states.follow_sets.map { |key, values| [goto_key(key), values.map(&:number)] }].to_json
end

grammar, states = build_transition_states("overlap")
initial = states.states.first
terminal = grammar.find_symbol_by_s_value!("A")
nonterminal = grammar.find_symbol_by_s_value!("start")
index = initial.transitions_by_symbol_number
shift = index.fetch(terminal.number)
goto = index.fetch(nonterminal.number)
cached = index.equal?(initial.transitions_by_symbol_number)
replacement = Lrama::State.new(states.states_count, nonterminal, goto.to_state.kernels)
initial.term_transitions
initial.nterm_transitions
initial.update_transition(goto, replacement)
updated = initial.transitions_by_symbol_number
proxy = Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: "proxy", kind: :ident), term: true, number: nonterminal.number)
puts ["index", terminal.token_id == nonterminal.token_id, cached, updated.equal?(index), updated.fetch(terminal.number).equal?(shift), updated.fetch(nonterminal.number).equal?(goto), initial.transition(proxy).equal?(replacement), transition_rows(initial)].to_json

_, states = build_transition_states("visit")
current = states.states.first.term_transitions.first.to_state
first = current.transitions.first
replacement = Lrama::State.new(states.states_count, first.next_sym, first.to_state.kernels)
visited = []
current.transitions.each do |transition|
  visited << transition.next_sym.name
  current.update_transition(transition, replacement) if transition.equal?(first)
end
puts ["visit", visited, transition_rows(current)].to_json

grammar, states = build_transition_states("stale")
current = states.states.first
transition = current.nterm_transitions.first
kernels = {current.kernels.first => true}
token = grammar.rules.last.rhs.first
current.follow_kernel_items[transition] = kernels
current.always_follows[transition] = Lrama::Bitmap.from_integer(token.number)
2.times do |pass|
  replacement = Lrama::State.new(states.states_count + pass, transition.next_sym, transition.to_state.kernels)
  current.update_transition(transition, replacement)
  live = current.transitions_by_symbol_number.fetch(transition.next_sym.number)
  puts ["stale", pass, transition_rows(current), current.follow_kernel_items[live].equal?(kernels), Lrama::Bitmap.to_array(current.always_follows[live]), current.follow_kernel_items.keys.map { |key| [key.next_sym.name, key.to_state.id] }].to_json
end

grammar, _ = build_transition_states("visit")
rule = grammar.rules.last
item = Lrama::State::Item.new(rule: rule, position: 0)
equivalent = rule.dup
equivalent.id += 100
different = rule.dup
different.rhs = rule.rhs.reverse
origin = Lrama::State.new(0, rule.rhs.first, [item, Lrama::State::Item.new(rule: equivalent, position: 0), Lrama::State::Item.new(rule: different, position: 0)])
successor = Lrama::State.new(1, rule.rhs.first, [])
successor.append_predecessor(origin)
matching = successor.predecessors_with_item(item.new_by_next_position).map { |state, entry| [state.id, entry.rule.id, entry.position] }
origin.closure = [item.new_by_next_position]
warmed = origin.items_for_rule(rule, 1).map { |entry| [entry.rule.id, entry.position] }
origin.closure = []
puts ["items", matching, warmed, origin.items_for_rule(rule, 1).map { |entry| [entry.rule.id, entry.position] }].to_json

_, states = build_transition_states("internal")
initial = states.states.first
target = initial.nterm_transitions.find { |entry| entry.next_sym.name == "target" }
closure = initial.closure
before = initial.internal_dependencies(target).map { |entry| goto_key(entry) }
initial.closure = []
empty = initial.internal_dependencies(target).map { |entry| goto_key(entry) }
initial.closure = closure
puts ["closure", before, empty, initial.internal_dependencies(target).map { |entry| goto_key(entry) }].to_json

receiver = Lrama::State.new(0, rule.rhs.first, [])
first = Lrama::State.new(1, rule.rhs.first, [])
second = Lrama::State.new(1, rule.rhs.first, [])
[first, second, first, second].each { |entry| receiver.append_predecessor(entry) }
puts ["predecessors", receiver.predecessors.map { |entry| [entry.equal?(first), entry.equal?(second)] }].to_json
