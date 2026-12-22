require "./conflict_counts"

module AnnotationPaths
  alias Item = Lrama::State::Item
  alias Symbol = Lrama::Grammar::Symbol
  alias Annotation = Lrama::State::InadequacyAnnotation
  alias Action = Annotation::Action
  alias Lookaheads = Hash(Item, Array(Symbol))

  # Source specs stub these contributions; keep that seam in the test fixture.
  class State < Lrama::State
    getter lhs_inputs = {} of Tuple(Symbol, Symbol) => Hash(Item, Bool)
    getter lhs_calls = [] of Tuple(Symbol, Symbol)

    def lhs_contributions(symbol : Symbol, token : Symbol)
      lhs_calls << {symbol, token}
      lhs_inputs.fetch({symbol, token}) { super }
    end
  end

  class CountingAnnotation < Annotation
    getter evaluations = [] of UInt64
    getter kernel_orders = [] of Array(Item)
    getter matrix_reads = 0

    def contribution_matrix : ContributionMatrix
      @matrix_reads += 1
      super
    end

    def dominant_contribution(lookaheads : Lookaheads, kernels : Array(Item)) : Array(Action)?
      evaluations << lookaheads.object_id
      kernel_orders << kernels
      super
    end
  end

  class Fixture
    getter grammar : Lrama::Grammar
    getter rule : Lrama::Grammar::Rule
    getter token : Symbol
    getter item : Item
    getter next_item : Item
    getter last_item : Item
    getter receiver : State
    getter origin : State
    getter actions : Array(Action)

    def initialize
      @grammar, _ = ConflictCountCases.build("%%\nstart: 'a' 'b';\n")
      @rule = @grammar.rules.last
      @token = @rule.rhs!.first
      @item = Item.new(@rule, 0)
      @next_item = @item.new_by_next_position
      @last_item = @next_item.new_by_next_position
      @receiver = State.new(0, @token, [@item, @next_item])
      @origin = State.new(1, @token, [] of Item)
      @actions = [Lrama::State::Action::Reduce.new(@next_item)] of Action
    end

    def entry(positions : Array(Int32)?, from : Lrama::State = origin, on : Symbol = token, with actions : Array(Action) = @actions) : Annotation
      Annotation.new(from, on, actions, {actions.first => positions.try { |values| Lrama::Bitmap.from_array(values) }} of Action => Lrama::Bitmap::Bitmap?)
    end

    def competing : CountingAnnotation
      actions = [@actions.first, Lrama::State::Action::Reduce.new(item)] of Action
      CountingAnnotation.new(origin, token, actions, {actions[0] => Set{0}, actions[1] => Set{1}} of Action => Lrama::Bitmap::Bitmap?)
    end

    def lookaheads(first : Array(Symbol) = [token], second : Array(Symbol) = [] of Symbol) : Lookaheads
      {item => first, next_item => second}
    end

    def propagation : Tuple(State, State)
      current = State.new(2, token, [next_item, last_item])
      predecessor = receiver
      predecessor.lane_items[current] = [{item, next_item}, {next_item, last_item}]
      predecessor.item_lookahead_set = lookaheads([] of Symbol, [token])
      {current, predecessor}
    end

    def lhs : Symbol
      rule.lhs || raise "Missing LHS"
    end
  end
end

module AnnotationPaths
  class State
    property inadequacies : Hash(Symbol, Array(AnnotationPaths::Action))?

    def inadequacy_list : Hash(Symbol, Array(AnnotationPaths::Action))
      inadequacies || super
    end
  end

  class PropagationState < State
    property callback : Proc(Lrama::State, Array(Annotation), Lrama::State::AnnotationIndexes, Bool)?

    def annotate_manifestation
    end

    def annotate_predecessor(predecessor : Lrama::State, annotations : Array(Annotation) = annotation_list, indexes : Lrama::State::AnnotationIndexes = Lrama::State::AnnotationIndexes.new) : Bool
      if callback = @callback
        callback.call(predecessor, annotations, indexes)
      else
        super
      end
    end
  end

  class Engine < Lrama::States
    property? observe_only = false
    getter visited = [] of Int32

    def annotations
      compute_inadequacy_annotations
    end

    def merge(state : Lrama::State, incoming : Lookaheads)
      merge_lookaheads(state, incoming)
    end

    def compute_one(state : Lrama::State, transition : Lrama::State::Transition, successor : Lrama::State)
      compute_state(state, transition, successor)
    end

    private def compute_state(state : Lrama::State, transition : Lrama::State::Transition, next_state : Lrama::State)
      visited << next_state.id
      super unless observe_only?
    end
  end
end

module AnnotationPaths
  class PropagatingState < State
    property incoming = Lookaheads.new

    def propagate_lookaheads(next_state : Lrama::State)
      incoming
    end
  end
end
