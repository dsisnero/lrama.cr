require "../../spec/support/item_origins"

module OriginObservations
  def self.pairs(origins)
    origins.map { |state, item| [state.id, item.rule.id, item.position] }
  end

  def self.gotos(transitions)
    transitions.map { |transition| [transition.from_state.id, transition.next_sym.number] }
  end
end

fixture = ItemOrigins::Fixture.new
cache = Lrama::State::ItemOriginsCache.new
origins = fixture.tail.item_origins(fixture.tail.kernels.first, cache)
queries = [fixture.left, fixture.right, fixture.tail].map(&.predecessor_queries)
dependencies = fixture.tail.predecessor_dependencies(fixture.target_goto, cache)
puts ["diamond", OriginObservations.pairs(origins), OriginObservations.gotos(dependencies), cache.size, fixture.tail.item_origins(fixture.tail.kernels.first, cache).same?(origins), queries == [fixture.left, fixture.right, fixture.tail].map(&.predecessor_queries)].to_json
third = ItemOrigins::State.new(6, fixture.rule.rhs!.first, fixture.first.kernels)
fixture.origin_goto(third)
fixture.right.append_predecessor(third)
puts ["refresh", OriginObservations.gotos(fixture.tail.predecessor_dependencies(fixture.target_goto, cache)), OriginObservations.gotos(fixture.tail.predecessor_dependencies(fixture.target_goto))].to_json

fixture = ItemOrigins::Fixture.new
engine = ItemOrigins::Engine.new(fixture.grammar)
engine.states.concat([fixture.first, fixture.second, fixture.left, fixture.right, fixture.tail])
relation = engine.dependencies
caches = [fixture.first, fixture.second, fixture.tail].map(&.dependency_caches.last)
first = caches.first
engine.dependencies
puts ["pass", OriginObservations.gotos(relation[fixture.target_goto]), caches.all?(&.same?(first)), fixture.tail.dependency_caches.last.same?(first)].to_json

fixture = ItemOrigins::Fixture.new
isolated = ItemOrigins::State.new(9, fixture.rule.rhs!.first, fixture.tail.kernels)
cache = Lrama::State::ItemOriginsCache.new
first = isolated.item_origins(isolated.kernels.first, cache)
puts ["empty", OriginObservations.pairs(first), isolated.item_origins(isolated.kernels.first, cache).same?(first), isolated.predecessor_queries, cache.size].to_json

fixture = ItemOrigins::Fixture.new
other = ItemOrigins::State.new(fixture.first.id, fixture.rule.rhs!.first, fixture.first.kernels)
fixture.right.append_predecessor(other)
cache = Lrama::State::ItemOriginsCache.new
origins = fixture.tail.item_origins(fixture.tail.kernels.first, cache)
puts ["identity", origins.map { |state, item| [state.id, item.position, state.same?(other), state.same?(fixture.first)] }, cache.size].to_json

fixture = ItemOrigins::Fixture.new
rule = fixture.rule.dup
rule.rhs = Array.new(2000, fixture.rule.rhs!.first)
chain = Array.new(2001) { |position| ItemOrigins::State.new(position, rule.rhs!.first, [ItemOrigins::Item.new(rule, position)]) }
chain.each_cons_pair { |previous, following| following.append_predecessor(previous) }
cache = Lrama::State::ItemOriginsCache.new
puts ["chain", OriginObservations.pairs(chain.last.item_origins(chain.last.kernels.first, cache)), cache.size].to_json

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
puts ["layers", OriginObservations.pairs(layers.last.last.item_origins(layers.last.last.kernels.first, cache)), cache.size, layers.flatten.sum(&.predecessor_queries)].to_json

fixture = ItemOrigins::Fixture.new
rule = fixture.rule.dup
rule.rhs = [fixture.target_goto.next_sym]
initial = ItemOrigins::State.new(0, fixture.rule.rhs!.first, [ItemOrigins::Item.new(rule, 0)])
transition = Lrama::State::Action::Goto.new(initial, rule.rhs!.first, [] of ItemOrigins::Item, fixture.tail)
puts ["zero", OriginObservations.gotos(initial.predecessor_dependencies(transition)), initial.predecessor_queries].to_json

JSON.parse(File.read("spec/fixtures/annotation_paths/cases.json")).as_a.each do |entry|
  grammar, _ = ConflictCountCases.build(entry["text"].as_s)
  # Compare the full graph with the ordinary pre-pruning vendor oracle.
  grammar.define["lr.keep-unreachable-state"] = "true"
  engine = ItemOrigins::Engine.new(grammar)
  empty = engine.gotos
  engine.compute
  cached = engine.gotos
  engine.prepare_origins
  cache = Lrama::State::ItemOriginsCache.new
  origins = engine.states.map do |state|
    [state.id, state.kernels.map { |item| [[item.rule.id, item.position], OriginObservations.pairs(state.item_origins(item, cache))] }]
  end
  relations = engine.dependencies.map { |key, values| [[key.from_state.id, key.next_sym.number], OriginObservations.gotos(values)] }
  puts ["relations", entry["name"].as_s, empty.empty?, cached.same?(empty), cached.same?(engine.gotos), origins, relations].to_json
  engine.compute_ielr
  rows = engine.states.map do |state|
    [state.id, state.transitions.map { |step| [step.next_sym.number, step.to_state.id] }, state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead.try(&.map(&.number)), reduce.selected_look_ahead.map(&.number)] }]
  end
  puts ["split", entry["name"].as_s, cached.same?(engine.gotos), engine.gotos.same?(engine.gotos), OriginObservations.gotos(engine.gotos), engine.sr_conflicts_count, engine.rr_conflicts_count, rows].to_json
end
