require "./spec_helper"
require "./support/conflict_counts"

# Current ruby/lrama state_spec.rb transition replacement contracts.
describe "State transition replacement" do
  it "preserves live traversal order when replacing a transition during iteration" do
    _, states = ConflictCountCases.build("%%\nstart: 'a' 'b' | 'a' 'c' | 'a' 'd';\n")
    current = states.states.first.term_transitions.first.to_state
    first = current.transitions.first
    order = current.transitions.map(&.next_sym)
    replacement = Lrama::State.new(states.states_count, first.next_sym, first.to_state.kernels)
    visited = [] of Lrama::Grammar::Symbol
    current.transitions.each do |transition|
      visited << transition.next_sym
      current.update_transition(transition, replacement) if transition.same?(first)
    end
    visited.should eq(order)
    current.transitions.map(&.next_sym).should eq(order)
    current.transitions.first.to_state.same?(replacement).should be_true
  end

  it "replaces the live goto and transfers its metadata when the caller has a stale handle" do
    grammar, states = ConflictCountCases.build("%%\nstart: 'a';\n")
    current = states.states.first
    transition = current.nterm_transitions.first
    count = current.transitions.size
    kernels = {current.kernels.first => true}
    tokens = [grammar.rules.last.rhs!.first]
    current.follow_kernel_items[transition] = kernels
    current.always_follows[transition] = tokens
    current.goto_follows[transition] = tokens.dup
    goto_tokens = current.goto_follows[transition]
    first = Lrama::State.new(states.states_count, transition.next_sym, transition.to_state.kernels)
    second = Lrama::State.new(states.states_count + 1, transition.next_sym, transition.to_state.kernels)
    current.update_transition(transition, first)
    intermediate = current.nterm_transitions.find { |entry| entry.next_sym == transition.next_sym } || raise "Missing intermediate goto"
    current.update_transition(transition, second)
    current.transitions.size.should eq(count)
    updated = current.nterm_transitions.find { |entry| entry.next_sym == transition.next_sym } || raise "Missing updated goto"
    updated.to_state.same?(second).should be_true
    current.follow_kernel_items[updated].same?(kernels).should be_true
    current.always_follows[updated].same?(tokens).should be_true
    current.goto_follows[updated].same?(goto_tokens).should be_true
    current.follow_kernel_items.has_key?(transition).should be_false
    current.follow_kernel_items.has_key?(intermediate).should be_false
    current.always_follows.has_key?(intermediate).should be_false
    current.goto_follows.has_key?(intermediate).should be_false
  end
  it "indexes grammar symbol numbers rather than overlapping terminal/nonterminal token codes" do
    grammar, states = ConflictCountCases.build("%token A 1\n%%\nstart: A;\n")
    initial = states.states.first
    terminal = grammar.find_symbol_by_s_value!("A")
    nonterminal = grammar.find_symbol_by_s_value!("start")
    terminal.token_id.should eq(nonterminal.token_id)
    index = initial.transitions_by_symbol_number
    initial.transitions_by_symbol_number.same?(index).should be_true
    shift = index[terminal.number]
    goto = index[nonterminal.number]
    shift.should be_a(Lrama::State::Action::Shift)
    goto.should be_a(Lrama::State::Action::Goto)
    replacement = Lrama::State.new(states.states_count, nonterminal, goto.to_state.kernels)
    initial.term_transitions
    initial.nterm_transitions
    initial.update_transition(goto, replacement)
    updated = initial.transitions_by_symbol_number
    updated.same?(index).should be_false
    updated[terminal.number].same?(shift).should be_true
    updated[nonterminal.number].same?(goto).should be_false
    updated[nonterminal.number].to_state.same?(replacement).should be_true
    initial.nterm_transitions.first.to_state.same?(replacement).should be_true
    proxy = Lrama::Grammar::Symbol.new(Lrama::Grammar::Symbol::Id.new(name: "proxy", kind: :ident), term: true, number: nonterminal.number)
    initial.transition(proxy).same?(replacement).should be_true
  end

  it "invalidates the native symbol index when transitions are recomputed" do
    _, states = ConflictCountCases.build("%%\nstart: 'a';\n")
    initial = states.states.first
    index = initial.transitions_by_symbol_number
    initial.compute_transitions_and_reduces
    rebuilt = initial.transitions_by_symbol_number
    rebuilt.same?(index).should be_false
    rebuilt.keys.should eq(index.keys)
    rebuilt.each { |number, entry| entry.same?(index[number]).should be_false }
    rebuilt.each { |number, entry| entry.to_state.same?(index[number].to_state).should be_true }
  end

  it "returns an empty index for a state without transitions" do
    _, states = ConflictCountCases.build("%%\nstart: 'a';\n")
    state = Lrama::State.new(100, states.states.first.accessing_symbol, [] of Lrama::State::Item)
    state.transitions_by_symbol_number.should be_empty
  end

  it "retains distinct predecessor objects with equal IDs in insertion order" do
    _, states = ConflictCountCases.build("%%\nstart: 'a';\n")
    symbol = states.states.first.accessing_symbol
    receiver = Lrama::State.new(0, symbol, [] of Lrama::State::Item)
    first = Lrama::State.new(1, symbol, [] of Lrama::State::Item)
    second = Lrama::State.new(1, symbol, [] of Lrama::State::Item)
    [first, second, first, second].each { |state| receiver.append_predecessor(state) }
    receiver.predecessors.map(&.object_id).should eq([first.object_id, second.object_id])
  end

  it "retains equivalent productions with different IDs and rebuilds the item index after closure assignment" do
    grammar, _ = ConflictCountCases.build("%%\nstart: 'a' 'b';\n")
    rule = grammar.rules.last
    equivalent = rule.dup
    equivalent.id = (rule.id || raise "Missing rule ID") + 100
    different = rule.dup
    different.rhs = rule.rhs!.reverse
    item = Lrama::State::Item.new(rule, 0)
    equal_item = Lrama::State::Item.new(equivalent, 0)
    unequal_item = Lrama::State::Item.new(different, 0)
    origin = Lrama::State.new(0, rule.rhs!.first, [item, equal_item, unequal_item])
    successor = Lrama::State.new(1, rule.rhs!.first, [] of Lrama::State::Item)
    successor.append_predecessor(origin)
    successor.predecessors_with_item(item.new_by_next_position).should eq([{origin, item}, {origin, equal_item}])
    origin.items_for_rule(rule, 0).should eq([item, equal_item])
    origin.closure = [item.new_by_next_position]
    origin.items_for_rule(rule, 1).should eq([item.new_by_next_position])
    origin.closure = [] of Lrama::State::Item
    origin.items_for_rule(rule, 1).should be_empty
  end

  it "rebuilds nullable internal dependencies when the closure is reassigned" do
    text = "%%\nstart: x | y;\nx: target optional | target | %empty;\ny: target 'z';\ntarget: 't';\noptional: %empty;\n"
    _, states = ConflictCountCases.build(text)
    initial = states.states.first
    target = initial.nterm_transitions.find { |entry| entry.next_sym.name == "target" } || raise "Missing target goto"
    x_goto = initial.nterm_transitions.find { |entry| entry.next_sym.name == "x" } || raise "Missing x goto"
    closure = initial.closure
    initial.internal_dependencies(target).should eq([x_goto])
    initial.nterm_transitions.each { |entry| initial.internal_dependencies(entry) }
    initial.closure = [] of Lrama::State::Item
    initial.internal_dependencies(target).should be_empty
    initial.closure = closure
    initial.internal_dependencies(target).should eq([x_goto])
  end
  it "preserves nullable suffix order, empty lookbacks and shared reduction targets" do
    grammar, states = ConflictCountCases.build("%%\nstart: maybe required maybe;\nmaybe: %empty | 'a';\nrequired: 'b';\n")
    rule = grammar.rules[1]
    initial = states.states.first
    middle = initial.transition(rule.rhs![0])
    last = middle.transition(rule.rhs![1])
    target = last.transition(rule.rhs![2])
    includes = states.includes_relation.map do |key, gotos|
      { {key.from_state.id, key.next_sym.name}, gotos.map { |entry| {entry.from_state.id, entry.next_sym.name} } }
    end
    includes.should eq([
      { {last.id, "maybe"}, [{initial.id, "start"}] },
      { {middle.id, "required"}, [{initial.id, "start"}] },
    ])
    rule_id = rule.id || raise "Missing rule ID"
    states.lookback_relation[target.id][rule_id].map { |entry| {entry.from_state.id, entry.next_sym.name} }.should eq([{initial.id, "start"}])
    empty = grammar.rules.find { |entry| entry.lhs.try(&.name) == "maybe" && entry.empty_rule? } || raise "Missing empty rule"
    empty_id = empty.id || raise "Missing empty rule ID"
    [initial, last].each do |origin|
      states.lookback_relation[origin.id][empty_id].map { |entry| {entry.from_state.id, entry.next_sym.name} }.should eq([{origin.id, "maybe"}])
    end
    reduction = grammar.rules.find { |entry| entry.lhs.try(&.name) == "maybe" && !entry.empty_rule? } || raise "Missing reduction"
    reduction_id = reduction.id || raise "Missing reduction ID"
    reduced = initial.transition(reduction.rhs!.first)
    states.lookback_relation[reduced.id][reduction_id].map(&.from_state.id).should eq([initial.id, last.id])
  end

  it "constructs includes edges for a long nullable suffix" do
    names = Array.new(20) { |index| "n#{index}" }
    text = "%%\nstart: #{names.join(' ')};\n" + names.map { |name| "#{name}: %empty | 'a';" }.join("\n")
    _, states = ConflictCountCases.build(text)
    states.includes_relation.size.should eq(20)
    states.includes_relation.values.each(&.size.should(eq(1)))
  end
  it "keeps existing lookahead arrays when IELR creates no split states" do
    _, states = ConflictCountCases.build("%%\nstart: start start | 'a';\n")
    count = states.states_count
    reduce = states.states.flat_map(&.reduces).find { |entry| entry.look_ahead && !entry.look_ahead.try(&.empty?) } || raise "Missing lookahead reduction"
    before = reduce.look_ahead || raise "Missing lookaheads"
    states.compute_ielr
    states.states_count.should eq(count)
    (reduce.look_ahead || raise "Missing lookaheads").same?(before).should be_true
  end

  it "resets all reduction lookahead metadata when IELR creates split states" do
    grammar, states = ConflictCountCases.build("%%\nstart: 'a' first 'd' | 'b' first 'e' | 'a' second 'e' | 'b' second 'd';\nfirst: 'c';\nsecond: 'c';\n")
    count = states.states_count
    states.states.flat_map(&.reduces).each do |reduce|
      reduce.look_ahead_sources = {grammar.eof_symbol! => [] of Lrama::State::Action::Goto}
    end
    states.compute_ielr
    states.states_count.should be > count
    states.states.flat_map(&.reduces).each do |reduce|
      reduce.look_ahead.should_not be_nil
      reduce.look_ahead_sources.should eq({} of Lrama::Grammar::Symbol => Array(Lrama::State::Action::Goto))
    end
    states.rr_conflicts_count.should eq(0)
  end
end
