require "./lr1_closure"

module Lrama
  # Follow paired LR(1) contexts along every LR(0) shift/goto path. Different
  # paths to the same origin remain separate contexts; their accepted tokens
  # must not be unioned merely because the origin state has the same ID.
  class PslrStateCompatibility
    alias ContextKey = Tuple(Int32, Lr1Closure::Signature)
    alias PairKey = Tuple(Int32, Lr1Closure::Signature, Lr1Closure::Signature)
    alias Pending = Tuple(Int32, Lr1Closure::Lookaheads, Lr1Closure::Lookaheads)
    alias Actions = Array(State::Action::Shift | State::Action::Reduce)

    record Context,
      accepted : Array(String),
      successors : Hash(Grammar::Symbol, Lr1Closure::Lookaheads)

    @cores : Array(State)
    @transitions : Array(Array(Tuple(Grammar::Symbol, Int32)))
    @scanner : PslrScannerCompatibility
    @contexts = {} of ContextKey => Context
    @compatible = {} of PairKey => Bool

    def initialize(@grammar : Grammar, states : Array(State))
      @cores = states.dup
      @transitions = @cores.map { |state| state.transitions.map { |step| {step.next_sym, step.to_state.id} } }
      spec = @grammar.lexer_spec || raise "PSLR requires a scanner specification"
      @scanner = PslrScannerCompatibility.new(spec)
    end

    def compatible?(state : State, left : Lr1Closure::Lookaheads, right : Lr1Closure::Lookaheads) : Bool
      root = pair_key(state.id, left, right)
      return true if root[1] == root[2]
      @compatible.fetch(root) { @compatible[root] = compare(state.id, left, right) }
    end

    private def compare(state_id : Int32, left : Lr1Closure::Lookaheads, right : Lr1Closure::Lookaheads) : Bool
      pending = [{state_id, left, right}] of Pending
      seen = Set{pair_key(state_id, left, right)}
      index = 0
      while index < pending.size
        id, a, b = pending[index]
        index += 1
        current_a = context(id, a)
        current_b = context(id, b)
        return false unless @scanner.compatible?(current_a.accepted, current_b.accepted)
        @transitions[id].each do |symbol, target|
          next_a = current_a.successors[symbol]
          next_b = current_b.successors[symbol]
          key = pair_key(target, next_a, next_b)
          next if key[1] == key[2]
          pending << {target, next_a, next_b} if seen.add?(key)
        end
      end
      seen.each { |key| @compatible[key] = true }
      true
    end

    private def pair_key(id : Int32, left : Lr1Closure::Lookaheads, right : Lr1Closure::Lookaheads) : PairKey
      {id, Lr1Closure.signature(left), Lr1Closure.signature(right)}
    end

    private def context(id : Int32, kernel : Lr1Closure::Lookaheads) : Context
      key = {id, Lr1Closure.signature(kernel)}
      @contexts.fetch(key) do
        items = Lr1Closure.compute(@grammar, kernel)
        successors = {} of Grammar::Symbol => Lr1Closure::Lookaheads
        @transitions[id].each do |symbol, _|
          next_kernel = {} of State::Item => Array(Grammar::Symbol)
          items.each do |item, lookaheads|
            next unless item.next_sym == symbol
            advanced = item.new_by_next_position
            next_kernel[advanced] = (next_kernel[advanced]? || [] of Grammar::Symbol) | lookaheads
          end
          successors[symbol] = next_kernel
        end
        @contexts[key] = Context.new(accepted_tokens(@cores[id], items), successors)
      end
    end

    private def accepted_tokens(core : State, items : Lr1Closure::Lookaheads) : Array(String)
      actions = {} of Grammar::Symbol => Actions
      core.term_transitions.each { |shift| (actions[shift.next_sym] ||= Actions.new) << shift }
      items.each do |item, lookaheads|
        next unless item.end_of_rule?
        reduce = State::Action::Reduce.new(item)
        lookaheads.each { |token| (actions[token] ||= Actions.new) << reduce }
      end
      actions.compact_map do |token, choices|
        resolution = State::InadequacyAnnotation.new(core, token, choices, State::InadequacyAnnotation::ContributionMatrix.new)
        token.name unless resolution.resolve_conflict(choices).empty?
      end
    end
  end
end
