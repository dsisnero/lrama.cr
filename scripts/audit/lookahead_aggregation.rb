require "json"
require_relative "../../lrama/lib/lrama"

module LookaheadAggregation
  class State < Lrama::State
    attr_reader :assignments
    def initialize(*args)
      super
      @assignments = []
      self._transitions = []
    end
    def set_look_ahead(rule, look_ahead)
      assignments << [rule.id, look_ahead.map(&:number)]
      super
    end
  end

  class Engine < Lrama::States
    attr_reader :materializations
    def initialize(*args)
      super
      @materializations = []
    end
    def configure(state, rows, follows)
      @states << state
      @lookback_relation[state.id] = rows
      @follow_sets = follows
    end
    def seed(state_id, rule_id, bitmap)
      (@la[state_id] ||= {})[rule_id] = bitmap
    end
    def aggregate
      compute_la
    end
    def raw_la
      @la.map { |state, rules| [state, rules.map { |rule, bitmap| [rule, Lrama::Bitmap.to_array(bitmap)] }] }
    end
    def bitmap_to_terms(bit)
      @materializations << Lrama::Bitmap.to_array(bit)
      super
    end
  end

  class Fixture
    attr_reader :engine, :state, :follows
    def initialize(mode)
      grammar = Lrama::Parser.new("%token A B C\n%%\nstart: left | right;\nleft: 'x';\nright: 'y';\n", "aggregation.y").parse
      grammar.prepare
      left, right = grammar.rules.last(2)
      left.id = 41
      right.id = 7
      tokens = %w[A B C].map { |name| grammar.find_symbol_by_s_value!(name) }
      @state = State.new(50, grammar.symbols.first, [])
      state.reduces = [left, right].map { |rule| Lrama::State::Action::Reduce.new(Lrama::State::Item.new(rule: rule, position: rule.rhs.length)) }
      state.reduces = [state.reduces.last] if %w[single shift].include?(mode)
      if mode == "shift"
        state._transitions = [[tokens.first, []]]
        state.set_items_to_state([], state)
      end
      gotos = 3.times.map do |index|
        origin = Lrama::State.new(100 + index, grammar.symbols.first, [])
        Lrama::State::Action::Goto.new(origin, left.lhs, [], state)
      end
      @follows = {
        gotos[0] => Lrama::Bitmap.from_array([tokens.last.number]),
        gotos[1] => Lrama::Bitmap.from_array([tokens.first.number]),
        gotos[2] => 0,
      }
      rows = {7 => [gotos[0], gotos[1], gotos[0], gotos[2]], 41 => [gotos[2], gotos[1]]}
      rows.delete(41) if %w[single shift many].include?(mode)
      rows = {7 => [gotos[2]], 41 => []} if mode == "empty"
      rows[7] = Array.new(200) { |index| gotos[index % 2] } if mode == "many"
      @engine = Engine.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
      engine.configure(state, rows, follows)
      engine.lookback_relation.clear if mode == "missing"
      engine.seed(state.id, 7, Lrama::Bitmap.from_array([tokens[1].number])) if mode == "seed"
    end
    def snapshot
      [engine.raw_la, state.assignments, engine.materializations,
       state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead&.map(&:number)] }]
    end
  end
end

JSON.parse(File.read("spec/fixtures/lookahead_aggregation/cases.json")).each do |mode|
  fixture = LookaheadAggregation::Fixture.new(mode)
  before = fixture.follows.dup
  fixture.engine.aggregate
  fixture.engine.aggregate if mode == "repeat"
  puts [mode, fixture.snapshot, fixture.follows == before].to_json
end

cases = JSON.parse(File.read("spec/fixtures/state_transitions/cases.json")) + JSON.parse(File.read("spec/fixtures/annotation_paths/cases.json"))
cases.each do |entry|
  ["lalr", "ielr"].each do |mode|
    grammar = Lrama::Parser.new("%define lr.type #{mode}\n#{entry['text']}", "aggregation.y").parse
    grammar.prepare
    grammar.validate!
    engine = Lrama::States.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
    engine.compute
    engine.compute_ielr if mode == "ielr"
    puts ["graph", entry["name"], mode, engine.sr_conflicts_count, engine.rr_conflicts_count,
          engine.la.map { |state, rules| [state, rules.map { |rule, terms| [rule, terms.map(&:number)] }] },
          engine.states.map { |state|
            [state.id, state.transitions.map { |step| [step.next_sym.number, step.to_state.id] },
             state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead&.map(&:number), reduce.selected_look_ahead.map(&:number)] }]
          }].to_json
  end
end
