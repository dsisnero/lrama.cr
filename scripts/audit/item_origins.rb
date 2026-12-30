require "json"
require_relative "../../lrama/lib/lrama"

module ItemOrigins
  class State < Lrama::State
    attr_reader :predecessor_queries, :dependency_caches
    def initialize(*args)
      super
      @predecessor_queries = 0
      @dependency_caches = []
      self._transitions = []
    end
    def predecessors_with_item(item)
      @predecessor_queries += 1
      super
    end
    def predecessor_dependencies(goto, cache = {})
      @dependency_caches << cache
      super
    end
  end

  class Fixture
    attr_reader :grammar, :rule, :first, :second, :left, :right, :tail
    def initialize
      @grammar = ItemOrigins.grammar("%%\nstart: 'a' 'b' target;\ntarget: 'c';\n")
      @rule = grammar.rules[1]
      token = rule.rhs.first
      @first = State.new(1, token, [Lrama::State::Item.new(rule: rule, position: 0)])
      @second = State.new(2, token, [Lrama::State::Item.new(rule: rule, position: 0)])
      @left = State.new(3, token, [Lrama::State::Item.new(rule: rule, position: 1)])
      @right = State.new(4, token, [Lrama::State::Item.new(rule: rule, position: 1)])
      @tail = State.new(5, rule.rhs[1], [Lrama::State::Item.new(rule: rule, position: 2)])
      [left, right].each do |middle|
        middle.append_predecessor(first)
        middle.append_predecessor(second)
      end
      tail.append_predecessor(left)
      tail.append_predecessor(right)
      [first, second].each { |state| origin_goto(state) }
      tail._transitions = [[rule.rhs.last, []]]
      tail.set_items_to_state([], tail)
    end
    def origin_goto(state)
      state._transitions = [[rule.lhs, []]]
      state.set_items_to_state([], tail)
    end
    def target_goto
      tail.nterm_transitions.first
    end
  end

  class Engine < Lrama::States
    def dependencies
      compute_goto_internal_or_predecessor_dependencies
    end
    def gotos
      nterm_transitions
    end
    def prepare_origins
      compute_predecessors
    end
  end

  def self.grammar(text)
    grammar = Lrama::Parser.new(text, "origins.y").parse
    grammar.prepare
    grammar.validate!
    grammar
  end
end

module OriginObservations
  def self.pairs(origins)
    origins.map { |state, item| [state.id, item.rule.id, item.position] }
  end
  def self.gotos(transitions)
    transitions.map { |transition| [transition.from_state.id, transition.next_sym.number] }
  end
end

fixture = ItemOrigins::Fixture.new
cache = {}
origins = fixture.tail.item_origins(fixture.tail.kernels.first, cache)
queries = [fixture.left, fixture.right, fixture.tail].map(&:predecessor_queries)
dependencies = fixture.tail.predecessor_dependencies(fixture.target_goto, cache)
puts ["diamond", OriginObservations.pairs(origins), OriginObservations.gotos(dependencies), cache.size, fixture.tail.item_origins(fixture.tail.kernels.first, cache).equal?(origins), queries == [fixture.left, fixture.right, fixture.tail].map(&:predecessor_queries)].to_json
third = ItemOrigins::State.new(6, fixture.rule.rhs.first, fixture.first.kernels)
fixture.origin_goto(third)
fixture.right.append_predecessor(third)
puts ["refresh", OriginObservations.gotos(fixture.tail.predecessor_dependencies(fixture.target_goto, cache)), OriginObservations.gotos(fixture.tail.predecessor_dependencies(fixture.target_goto))].to_json

fixture = ItemOrigins::Fixture.new
engine = ItemOrigins::Engine.new(fixture.grammar, Lrama::Tracer.new(Lrama::Logger.new))
engine.states.concat([fixture.first, fixture.second, fixture.left, fixture.right, fixture.tail])
relation = engine.dependencies
caches = [fixture.first, fixture.second, fixture.tail].map { |state| state.dependency_caches.last }
first = caches.first
engine.dependencies
puts ["pass", OriginObservations.gotos(relation[fixture.target_goto]), caches.all? { |value| value.equal?(first) }, fixture.tail.dependency_caches.last.equal?(first)].to_json

fixture = ItemOrigins::Fixture.new
isolated = ItemOrigins::State.new(9, fixture.rule.rhs.first, fixture.tail.kernels)
cache = {}
first = isolated.item_origins(isolated.kernels.first, cache)
puts ["empty", OriginObservations.pairs(first), isolated.item_origins(isolated.kernels.first, cache).equal?(first), isolated.predecessor_queries, cache.size].to_json

fixture = ItemOrigins::Fixture.new
other = ItemOrigins::State.new(fixture.first.id, fixture.rule.rhs.first, fixture.first.kernels)
fixture.right.append_predecessor(other)
cache = {}
origins = fixture.tail.item_origins(fixture.tail.kernels.first, cache)
puts ["identity", origins.map { |state, item| [state.id, item.position, state.equal?(other), state.equal?(fixture.first)] }, cache.size].to_json

fixture = ItemOrigins::Fixture.new
rule = fixture.rule.dup
rule.rhs = Array.new(2000, fixture.rule.rhs.first)
chain = Array.new(2001) { |position| ItemOrigins::State.new(position, rule.rhs.first, [Lrama::State::Item.new(rule: rule, position: position)]) }
chain.each_cons(2) { |previous, following| following.append_predecessor(previous) }
cache = {}
puts ["chain", OriginObservations.pairs(chain.last.item_origins(chain.last.kernels.first, cache)), cache.size].to_json

fixture = ItemOrigins::Fixture.new
rule = fixture.rule.dup
rule.rhs = Array.new(21, fixture.rule.rhs.first)
layers = Array.new(21) do |position|
  Array.new(2) { |branch| ItemOrigins::State.new(position * 2 + branch, rule.rhs.first, [Lrama::State::Item.new(rule: rule, position: position)]) }
end
layers.each_cons(2) do |previous, following|
  following.each { |state| previous.each { |predecessor| state.append_predecessor(predecessor) } }
end
cache = {}
puts ["layers", OriginObservations.pairs(layers.last.last.item_origins(layers.last.last.kernels.first, cache)), cache.size, layers.flatten.sum(&:predecessor_queries)].to_json

fixture = ItemOrigins::Fixture.new
rule = fixture.rule.dup
rule.rhs = [fixture.target_goto.next_sym]
initial = ItemOrigins::State.new(0, fixture.rule.rhs.first, [Lrama::State::Item.new(rule: rule, position: 0)])
transition = Lrama::State::Action::Goto.new(initial, rule.rhs.first, [], fixture.tail)
puts ["zero", OriginObservations.gotos(initial.predecessor_dependencies(transition)), initial.predecessor_queries].to_json

JSON.parse(File.read("spec/fixtures/annotation_paths/cases.json")).each do |entry|
  grammar = ItemOrigins.grammar(entry["text"])
  # Compare the full graph with the ordinary pre-pruning vendor oracle.
  grammar.define["lr.keep-unreachable-state"] = "true"
  engine = ItemOrigins::Engine.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
  empty = engine.gotos
  engine.compute
  cached = engine.gotos
  engine.prepare_origins
  cache = {}
  origins = engine.states.map do |state|
    [state.id, state.kernels.map { |item| [[item.rule.id, item.position], OriginObservations.pairs(state.item_origins(item, cache))] }]
  end
  relations = engine.dependencies.map { |key, values| [[key.from_state.id, key.next_sym.number], OriginObservations.gotos(values)] }
  puts ["relations", entry["name"], empty.empty?, cached.equal?(empty), cached.equal?(engine.gotos), origins, relations].to_json
  engine.compute_ielr
  rows = engine.states.map do |state|
    [state.id, state.transitions.map { |step| [step.next_sym.number, step.to_state.id] }, state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead&.map(&:number), reduce.selected_look_ahead.map(&:number)] }]
  end
  puts ["split", entry["name"], cached.equal?(engine.gotos), engine.gotos.equal?(engine.gotos), OriginObservations.gotos(engine.gotos), engine.sr_conflicts_count, engine.rr_conflicts_count, rows].to_json
end
