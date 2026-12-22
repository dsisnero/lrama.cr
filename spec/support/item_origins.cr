require "./conflict_counts"

module ItemOrigins
  alias Item = Lrama::State::Item

  class State < Lrama::State
    getter predecessor_queries = 0

    def predecessors_with_item(item : Item)
      @predecessor_queries += 1
      super
    end
  end

  class Fixture
    getter grammar : Lrama::Grammar
    getter rule : Lrama::Grammar::Rule
    getter first : State
    getter second : State
    getter left : State
    getter right : State
    getter tail : State

    def initialize
      @grammar, _ = ConflictCountCases.build("%%\nstart: 'a' 'b' target;\ntarget: 'c';\n")
      @rule = @grammar.rules[1]
      token = @rule.rhs!.first
      @first = State.new(1, token, [Item.new(@rule, 0)])
      @second = State.new(2, token, [Item.new(@rule, 0)])
      @left = State.new(3, token, [Item.new(@rule, 1)])
      @right = State.new(4, token, [Item.new(@rule, 1)])
      @tail = State.new(5, @rule.rhs![1], [Item.new(@rule, 2)])
      [@left, @right].each do |middle|
        middle.append_predecessor(@first)
        middle.append_predecessor(@second)
      end
      @tail.append_predecessor(@left)
      @tail.append_predecessor(@right)
      [@first, @second].each { |state| origin_goto(state) }
      @tail._transitions = [{@rule.rhs!.last, [] of Item}]
      @tail.set_items_to_state([] of Item, @tail)
    end

    def origin_goto(state : State)
      lhs = rule.lhs || raise "Missing LHS"
      state._transitions = [{lhs, [] of Item}]
      state.set_items_to_state([] of Item, tail)
    end

    def target_goto
      tail.nterm_transitions.first
    end
  end
end

module ItemOrigins
  class State
    getter dependency_caches = [] of Lrama::State::ItemOriginsCache

    def predecessor_dependencies(goto : Action::Goto, cache : Lrama::State::ItemOriginsCache = Lrama::State::ItemOriginsCache.new)
      dependency_caches << cache
      super
    end
  end

  class Engine < Lrama::States
    def dependencies
      compute_goto_internal_or_predecessor_dependencies
    end

    def gotos
      nterm_transitions
    end
  end
end

module ItemOrigins
  class Engine
    def prepare_origins
      compute_predecessors
    end
  end
end
