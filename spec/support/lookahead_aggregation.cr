require "./conflict_counts"

module LookaheadAggregation
  alias Rule = Lrama::Grammar::Rule
  alias Token = Lrama::Grammar::Symbol
  alias Goto = Lrama::State::Action::Goto
  alias Bitmap = Lrama::Bitmap::Bitmap

  class State < Lrama::State
    getter assignments = [] of Tuple(Int32, Array(Int32))

    def set_look_ahead(rule : Rule, look_ahead : Array(Token))
      assignments << {rule.id || raise("Missing rule ID"), look_ahead.map { |term| term.number || raise "Missing symbol number" }}
      super
    end
  end

  class Engine < Lrama::States
    getter materializations = [] of Array(Int32)

    def configure(state : State, rows : Hash(Int32, Array(Goto)), follows : Hash(Goto, Bitmap))
      @states << state
      @lookback_relation[state.id] = rows
      @follow_sets = follows
    end

    def seed(state_id : Int32, rule_id : Int32, bitmap : Bitmap)
      (@la[state_id] ||= {} of Int32 => Bitmap)[rule_id] = bitmap
    end

    def aggregate
      compute_la
    end

    def raw_la
      @la.map { |state, rules| {state, rules.map { |rule, bitmap| {rule, Lrama::Bitmap.to_array(bitmap)} }} }
    end

    private def bitmap_to_terms(bit : Bitmap)
      @materializations << Lrama::Bitmap.to_array(bit)
      super
    end
  end

  class Fixture
    getter engine : Engine
    getter state : State
    getter grammar : Lrama::Grammar
    getter follows : Hash(Goto, Bitmap)
    getter tokens : Array(Token)

    def initialize(mode : String)
      @grammar, _ = ConflictCountCases.build("%token A B C\n%%\nstart: left | right;\nleft: 'x';\nright: 'y';\n")
      left, right = grammar.rules.last(2)
      left.id = 41
      right.id = 7
      @tokens = %w[A B C].map { |name| grammar.find_symbol_by_s_value!(name) }
      @state = State.new(50, grammar.symbols.first, [] of Lrama::State::Item)
      state.reduces = [left, right].map { |rule| Lrama::State::Action::Reduce.new(Lrama::State::Item.new(rule, rule.rhs!.size)) }
      state.reduces = [state.reduces.last] if mode.in?("single", "shift")
      if mode == "shift"
        state._transitions = [{tokens.first, [] of Lrama::State::Item}]
        state.set_items_to_state([] of Lrama::State::Item, state)
      end
      gotos = Array.new(3) do |index|
        origin = Lrama::State.new(100 + index, grammar.symbols.first, [] of Lrama::State::Item)
        Goto.new(origin, left.lhs || raise("Missing lhs"), [] of Lrama::State::Item, state)
      end
      @follows = {
        gotos[0] => Lrama::Bitmap.from_array([tokens.last.number || raise "Missing number"]),
        gotos[1] => Lrama::Bitmap.from_array([tokens.first.number || raise "Missing number"]),
        gotos[2] => Bitmap.new,
      }
      rows = {7 => [gotos[0], gotos[1], gotos[0], gotos[2]], 41 => [gotos[2], gotos[1]]}
      rows.delete(41) if mode.in?("single", "shift", "many")
      rows = {7 => [gotos[2]], 41 => [] of Goto} if mode == "empty"
      rows[7] = Array.new(200) { |index| gotos[index % 2] } if mode == "many"
      @engine = Engine.new(grammar)
      engine.configure(state, rows, follows)
      engine.lookback_relation.clear if mode == "missing"
      engine.seed(state.id, 7, Lrama::Bitmap.from_array([tokens[1].number || raise "Missing number"])) if mode == "seed"
    end

    def snapshot
      {engine.raw_la, state.assignments, engine.materializations,
       state.reduces.map { |reduce| {reduce.rule.id, reduce.look_ahead.try(&.map(&.number))} }}
    end
  end
end
