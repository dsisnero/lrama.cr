require "./state/action"
require "./state/inadequacy_annotation"
require "./state/reduce_reduce_conflict"
require "./state/resolved_conflict"
require "./state/shift_reduce_conflict"
require "./state/item"

module Lrama
  class State
    alias Transition = Action::Shift | Action::Goto
    alias ItemLookaheadDependency = Tuple(State, Item, Array(Tuple(State, Item)))

    getter id : Int32
    getter accessing_symbol : Grammar::Symbol
    getter kernels : Array(Item)
    getter items : Array(Item)
    getter items_to_state : Hash(Array(Item), State)
    getter lane_items : Hash(State, Array(Tuple(Item, Item)))
    getter predecessors : Array(State)
    getter closure : Array(Item)
    getter conflicts : Array(ShiftReduceConflict | ReduceReduceConflict)
    getter resolved_conflicts : Array(ResolvedConflict)
    getter default_reduction_rule : Grammar::Rule?
    getter annotation_list : Array(InadequacyAnnotation)
    property ielr_isocores : Array(State) = [] of State
    property? lookaheads_recomputed : Bool
    getter follow_kernel_items : Hash(Action::Goto, Hash(Item, Bool))
    getter always_follows : Hash(Action::Goto, Array(Grammar::Symbol))
    getter goto_follows : Hash(Action::Goto, Array(Grammar::Symbol))

    property _transitions : Array(Tuple(Grammar::Symbol, Array(Item)))
    property reduces : Array(Action::Reduce)

    @lane_items_by_symbol : Hash(Grammar::Symbol, Array(Tuple(Item, Item)))
    @transitions_cache : Array(Transition)?
    @transitions_by_symbol_number_cache : Hash(Int32?, Transition)?
    @item_index : Hash(Tuple(Grammar::Symbol?, Int32?, Int32), Array(Item))?
    @internal_dependency_symbols : Hash(Grammar::Symbol, Set(Grammar::Symbol))?
    @predecessor_set : Set(State)?
    @nterm_transitions_cache : Array(Action::Goto)?
    @term_transitions_cache : Array(Action::Shift)?
    @internal_dependencies : Hash(Action::Goto, Array(Action::Goto))
    @successor_dependencies : Hash(Action::Goto, Array(Action::Goto))
    @lookahead_set_filters : Hash(Item, Array(Grammar::Symbol))?
    @inadequacy_list : Hash(Grammar::Symbol, Array(Action::Shift | Action::Reduce))?
    @item_lookahead_set : Hash(Item, Array(Grammar::Symbol))?
    @lalr_isocore : State?
    @lhs_contributions : Hash(Grammar::Symbol, Hash(Grammar::Symbol, Hash(Item, Bool))) = {} of Grammar::Symbol => Hash(Grammar::Symbol, Hash(Item, Bool))

    def initialize(@id : Int32, @accessing_symbol : Grammar::Symbol, @kernels : Array(Item))
      @items = @kernels
      @items_to_state = {} of Array(Item) => State
      @reduces = [] of Action::Reduce
      @_transitions = [] of Tuple(Grammar::Symbol, Array(Item))
      @closure = [] of Item
      @predecessors = [] of State
      @lane_items = {} of State => Array(Tuple(Item, Item))
      @lane_items_by_symbol = {} of Grammar::Symbol => Array(Tuple(Item, Item))
      @transitions_cache = nil
      @transitions_by_symbol_number_cache = nil
      @nterm_transitions_cache = nil
      @term_transitions_cache = nil
      @conflicts = [] of ShiftReduceConflict | ReduceReduceConflict
      @resolved_conflicts = [] of ResolvedConflict
      @default_reduction_rule = nil
      @internal_dependencies = {} of Action::Goto => Array(Action::Goto)
      @successor_dependencies = {} of Action::Goto => Array(Action::Goto)
      @annotation_list = [] of InadequacyAnnotation
      @lookaheads_recomputed = false
      @follow_kernel_items = {} of Action::Goto => Hash(Item, Bool)
      @always_follows = {} of Action::Goto => Array(Grammar::Symbol)
      @goto_follows = {} of Action::Goto => Array(Grammar::Symbol)
      @lalr_isocore = self
      @ielr_isocores << self
    end

    def ==(other : State)
      id == other.id
    end

    def lalr_isocore : State
      @lalr_isocore || self
    end

    def lalr_isocore=(state : State)
      @lalr_isocore = state
    end

    def closure=(closure : Array(Item))
      @closure = closure
      @items = @kernels + @closure
      @item_index = nil
      @internal_dependency_symbols = nil
      @internal_dependencies.clear
    end

    def non_default_reduces
      reduces.reject(&.default_reduction)
    end

    def default_reduction_rule=(rule : Grammar::Rule)
      @default_reduction_rule = rule
      reduces.each do |reduce|
        reduce.default_reduction = true if reduce.rule == rule
      end
    end

    def compute_transitions_and_reduces
      transitions = Hash(Grammar::Symbol, Array(Item)).new { |hash, key| hash[key] = [] of Item }
      @lane_items_by_symbol = Hash(Grammar::Symbol, Array(Tuple(Item, Item))).new do |hash, key|
        hash[key] = [] of Tuple(Item, Item)
      end
      reduces = [] of Action::Reduce

      items.each do |item|
        if item.end_of_rule?
          reduces << Action::Reduce.new(item)
        else
          next_sym = item.next_sym
          next unless next_sym
          next_item = item.new_by_next_position
          transitions[next_sym] << next_item
          @lane_items_by_symbol[next_sym] << {item, next_item}
        end
      end

      @_transitions = transitions.to_a.sort_by do |next_sym, _|
        next_sym.number || 0
      end
      @reduces = reduces
      @transitions_cache = nil
      @transitions_by_symbol_number_cache = nil
      @nterm_transitions_cache = nil
      @term_transitions_cache = nil
    end

    def set_lane_items(next_sym : Grammar::Symbol, next_state : State)
      @lane_items[next_state] = @lane_items_by_symbol[next_sym]
    end

    def set_items_to_state(items : Array(Item), next_state : State)
      @items_to_state[items] = next_state
    end

    def set_look_ahead(rule : Grammar::Rule, look_ahead : Array(Grammar::Symbol))
      reduce_action = reduces.find { |action| action.rule.id == rule.id }
      reduce_action.try(&.look_ahead=(look_ahead))
    end

    def set_look_ahead_sources(rule : Grammar::Rule, sources : Hash(Grammar::Symbol, Array(Action::Goto)))
      reduce_action = reduces.find { |action| action.rule.id == rule.id }
      reduce_action.try(&.look_ahead_sources=(sources))
    end

    def nterm_transitions
      @nterm_transitions_cache ||= transitions.select(Action::Goto)
    end

    def term_transitions
      @term_transitions_cache ||= transitions.select(Action::Shift)
    end

    def selected_term_transitions
      term_transitions.reject(&.not_selected)
    end

    def transitions
      @transitions_cache ||= @_transitions.map do |next_sym, to_items|
        to_state = @items_to_state[to_items]
        if next_sym.term?
          Action::Shift.new(self, next_sym, to_items, to_state)
        else
          Action::Goto.new(self, next_sym, to_items, to_state)
        end
      end
    end

    def transitions_by_symbol_number : Hash(Int32?, Transition)
      @transitions_by_symbol_number_cache ||= transitions.to_h { |entry| {entry.next_sym.number, entry} }
    end

    def transition(sym : Grammar::Symbol)
      transitions_by_symbol_number[sym.number]?.try(&.to_state) || raise "Can not transit by #{sym} #{self}"
    end

    def find_reduce_by_item!(item : Item)
      reduces.find { |reduce| reduce.item == item } || raise "reduce is not found. #{item}"
    end

    def update_transition(transition : Transition, next_state : State)
      set_items_to_state(transition.to_items, next_state)
      next_state.append_predecessor(self)
      update_transitions_caches(transition)
    end

    def update_transitions_caches(transition : Transition)
      new_transition =
        if transition.next_sym.term?
          Action::Shift.new(self, transition.next_sym, transition.to_items, @items_to_state[transition.to_items])
        else
          Action::Goto.new(self, transition.next_sym, transition.to_items, @items_to_state[transition.to_items])
        end

      transitions.map! do |current|
        next current unless current.next_sym == transition.next_sym
        if new_transition.is_a?(Action::Goto) && current.is_a?(Action::Goto)
          transfer_goto_metadata(current, new_transition)
        end
        new_transition
      end
      @nterm_transitions_cache = nil
      @term_transitions_cache = nil
      @transitions_by_symbol_number_cache = nil
    end

    private def transfer_goto_metadata(current : Action::Goto, replacement : Action::Goto)
      if follow_items = @follow_kernel_items.delete(current)
        @follow_kernel_items[replacement] = follow_items
      end
      if always_terms = @always_follows.delete(current)
        @always_follows[replacement] = always_terms
      end
      if goto_terms = @goto_follows.delete(current)
        @goto_follows[replacement] = goto_terms
      end
    end

    def has_conflicts?
      !@conflicts.empty?
    end

    def sr_conflicts
      @conflicts.select { |conflict| conflict.type == :shift_reduce }
    end

    def rr_conflicts
      @conflicts.select { |conflict| conflict.type == :reduce_reduce }
    end

    def sr_conflicts_count : Int32
      return 0 if @conflicts.empty?
      symbols = Set(Grammar::Symbol).new
      @conflicts.each do |conflict|
        next unless conflict.is_a?(ShiftReduceConflict)
        conflict.symbols.each { |symbol| symbols << symbol }
      end
      symbols.size
    end

    def rr_conflicts_count : Int32
      return 0 if @conflicts.empty?
      contributions = Set(Tuple(Grammar::Symbol, Action::Reduce)).new
      @conflicts.each do |conflict|
        next unless conflict.is_a?(ReduceReduceConflict)
        conflict.symbols.each { |symbol| contributions << {symbol, conflict.reduce2} }
      end
      contributions.size
    end

    def clear_conflicts
      @conflicts = [] of ShiftReduceConflict | ReduceReduceConflict
      @resolved_conflicts = [] of ResolvedConflict
      @default_reduction_rule = nil
      term_transitions.each(&.clear_conflicts)
      reduces.each(&.clear_conflicts)
    end

    def split_state?
      lalr_isocore != self
    end

    def propagate_lookaheads(next_state : State)
      next_state.kernels.map do |next_kernel|
        lookahead_sets =
          if next_kernel.position > 1
            kernel = kernels.find(&.predecessor_item_of?(next_kernel))
            item_lookahead_set[kernel]
          else
            goto_follow_set(next_kernel.rule.lhs || raise "Rule lhs missing")
          end
        {next_kernel, lookahead_sets & next_state.lookahead_set_filters[next_kernel]}
      end.to_h
    end

    def compatible?(filtered_lookahead : Hash(Item, Array(Grammar::Symbol)))
      !lookaheads_recomputed? || lalr_isocore.annotation_list.all? do |ann|
        a = ann.dominant_contribution(item_lookahead_set)
        b = ann.dominant_contribution(filtered_lookahead)
        a.nil? || b.nil? || a == b
      end
    end

    def lookahead_set_filters
      @lookahead_set_filters ||= kernels.map do |kernel|
        {kernel, lalr_isocore.annotation_list.select(&.contributed?(kernel)).map(&.token)}
      end.to_h
    end

    def inadequacy_list : Hash(Grammar::Symbol, Array(Action::Shift | Action::Reduce))
      cached = @inadequacy_list
      return cached if cached

      list = {} of Grammar::Symbol => Array(Action::Shift | Action::Reduce)
      term_transitions.each do |shift|
        list[shift.next_sym] ||= [] of Action::Shift | Action::Reduce
        list[shift.next_sym] << shift
      end
      reduces.each do |reduce|
        lookahead = reduce.look_ahead
        next unless lookahead
        lookahead.each do |token|
          list[token] ||= [] of Action::Shift | Action::Reduce
          list[token] << reduce
        end
      end

      result = list.select { |_, actions| actions.size > 1 }
      @inadequacy_list = result
      result
    end

    def annotate_manifestation
      inadequacy_list.each do |token, actions|
        matrix = actions.map do |action|
          if action.is_a?(Action::Shift)
            {action, nil}
          else
            rule = action.item.rule
            contributions =
              if rule.empty_rule?
                lhs = rule.lhs || raise "Rule lhs missing"
                lhs_contributions(lhs, token)
              else
                kernels.map { |kernel| {kernel, kernel.rule == rule && kernel.end_of_rule?} }.to_h
              end
            {action, contributions}
          end
        end.to_h
        @annotation_list << InadequacyAnnotation.new(self, token, actions, matrix)
      end
    end

    def annotate_predecessor(predecessor : State)
      propagating_list = annotation_list.compact_map do |ann|
        matrix = ann.contribution_matrix.map do |action, contributions|
          if contributions.nil?
            {action, nil}
          elsif first_kernels.any? do |kernel|
                  lhs = kernel.rule.lhs || raise "Rule lhs missing"
                  contributions[kernel]? && predecessor.lhs_contributions(lhs, ann.token).empty?
                end
            {action, nil}
          else
            cs = predecessor.lane_items[self].map do |pred_kernel, kernel|
              lhs = kernel.rule.lhs || raise "Rule lhs missing"
              kernel_contribution = contributions[kernel]?
              contributed =
                if kernel_contribution
                  (kernel.position > 1 && predecessor.item_lookahead_set[pred_kernel].includes?(ann.token)) ||
                    (kernel.position == 1 && predecessor.lhs_contributions(lhs, ann.token)[pred_kernel]? == true)
                else
                  false
                end
              {pred_kernel, contributed}
            end.to_h
            {action, cs}
          end
        end.to_h

        next if matrix.all? { |_, contributions| contributions.nil? || contributions.all? { |_, contributed| !contributed } }
        InadequacyAnnotation.new(ann.state, ann.token, ann.actions, matrix)
      end

      predecessor.append_annotation_list(propagating_list)
    end

    def append_annotation_list(propagating_list : Array(InadequacyAnnotation))
      return if propagating_list.empty?

      annotation_list.each do |ann|
        merging_list = propagating_list.select do |incoming|
          incoming.state == ann.state && incoming.token == ann.token && incoming.actions == ann.actions
        end
        ann.merge_matrix(merging_list.map(&.contribution_matrix))
        propagating_list -= merging_list
      end

      @annotation_list += propagating_list
    end

    def first_kernels
      kernels.select { |kernel| kernel.position == 1 }
    end

    def lhs_contributions(sym : Grammar::Symbol, token : Grammar::Symbol)
      return @lhs_contributions[sym][token] if @lhs_contributions[sym]? && @lhs_contributions[sym][token]?

      transition = transitions_by_symbol_number[sym.number]?.as?(Action::Goto)
      raise "Goto not found for #{sym} on state #{id}" unless transition
      @lhs_contributions[sym] ||= {} of Grammar::Symbol => Hash(Item, Bool)
      @lhs_contributions[sym][token] =
        if always_follows[transition].includes?(token)
          {} of Item => Bool
        else
          kernels.map { |kernel| {kernel, follow_kernel_items[transition][kernel] && item_lookahead_set[kernel].includes?(token)} }.to_h
        end
      @lhs_contributions[sym][token]
    end

    def item_lookahead_set : Hash(Item, Array(Grammar::Symbol))
      cached = @item_lookahead_set
      return cached if cached
      pending = [self]
      dependencies = {} of Int32 => Array(ItemLookaheadDependency)
      while state = pending.pop?
        state.collect_item_lookahead_dependencies(pending, dependencies)
      end
      dependencies.keys.sort!.each do |position|
        dependencies[position].each do |dependency_state, item, predecessors|
          dependency_state.item_lookahead_set[item] = predecessors.reduce([] of Grammar::Symbol) do |symbols, pair|
            symbols | pair[0].item_lookahead_set[pair[1]]
          end
        end
      end
      @item_lookahead_set || raise "Missing item lookahead set"
    end

    protected def collect_item_lookahead_dependencies(pending : Array(State), dependencies : Hash(Int32, Array(ItemLookaheadDependency))) : Nil
      return if @item_lookahead_set
      lookaheads = {} of Item => Array(Grammar::Symbol)
      @item_lookahead_set = lookaheads
      kernels.each do |item|
        if item.rule.lhs.try(&.accept_symbol?)
          lookaheads[item] = [] of Grammar::Symbol
        elsif item.position == 1
          lookaheads[item] = @predecessors.reduce([] of Grammar::Symbol) do |symbols, predecessor|
            transition = predecessor.transitions_by_symbol_number[item.rule.lhs.try(&.number)]?.as?(Action::Goto)
            raise "Missing goto action" unless transition
            symbols | predecessor.goto_follows[transition]
          end
        else
          predecessors = predecessors_with_item(item)
          (dependencies[item.position] ||= [] of ItemLookaheadDependency) << {self, item, predecessors}
          predecessors.each { |predecessor, _| pending << predecessor }
        end
      end
    end

    def item_lookahead_set=(set : Hash(Item, Array(Grammar::Symbol)))
      @item_lookahead_set = set
    end

    def predecessors_with_item(item : Item)
      result = [] of Tuple(State, Item)
      @predecessors.each do |pre|
        pre.items_for_rule(item.rule, item.position - 1).each do |candidate|
          result << {pre, candidate}
        end
      end
      result
    end

    def items_for_rule(rule : Grammar::Rule, position : Int32) : Array(Item)
      index = (@item_index ||= @items.group_by { |item| {item.rule.lhs, item.rule.lineno, item.position} })
      candidates = index[{rule.lhs, rule.lineno, position}]? || [] of Item
      candidates.select { |item| item.rule == rule }
    end

    def goto_follow_set(nterm_token : Grammar::Symbol)
      return [] of Grammar::Symbol if nterm_token.accept_symbol?
      core = lalr_isocore
      goto_action = core.transitions_by_symbol_number[nterm_token.number]?.as?(Action::Goto)
      raise "Goto not found for #{nterm_token} on state #{core.id}" unless goto_action
      @kernels
        .select { |kernel| core.follow_kernel_items[goto_action][kernel] }
        .map { |kernel| item_lookahead_set[kernel] }
        .reduce(core.always_follows[goto_action]) { |result, terms| result | terms }
    end

    def internal_dependencies(goto : Action::Goto)
      return @internal_dependencies[goto] if @internal_dependencies[goto]?

      symbols = internal_dependency_symbols[goto.next_sym]?
      @internal_dependencies[goto] = nterm_transitions.select { |entry| symbols.try(&.includes?(entry.next_sym)) }
    end

    private def internal_dependency_symbols
      @internal_dependency_symbols ||= begin
        symbols = {} of Grammar::Symbol => Set(Grammar::Symbol)
        @items.each do |item|
          next unless item.position == 0
          next_sym = item.next_sym
          next unless next_sym && item.symbols_after_transition.all?(&.nullable)
          lhs = item.rule.lhs
          next unless lhs
          (symbols[next_sym] ||= Set(Grammar::Symbol).new) << lhs
        end
        symbols
      end
    end

    def successor_dependencies(goto : Action::Goto)
      return @successor_dependencies[goto] if @successor_dependencies[goto]?

      @successor_dependencies[goto] = goto.to_state.nterm_transitions.select { |next_goto| next_goto.next_sym.nullable == true }
    end

    def predecessor_dependencies(goto : Action::Goto)
      state_items = [] of Tuple(State, Item)
      @kernels.select do |kernel|
        kernel.next_sym == goto.next_sym && kernel.symbols_after_transition.all?(&.nullable)
      end.each do |item|
        queue = predecessors_with_item(item)
        until queue.empty?
          st, it = queue.pop
          if it.position == 0
            state_items << {st, it}
          else
            st.predecessors_with_item(it).each { |pair| queue << pair }
          end
        end
      end

      state_items.compact_map do |state, item|
        state.transitions_by_symbol_number[item.rule.lhs.try(&.number)]?.as?(Action::Goto)
      end
    end

    def append_predecessor(prev_state : State)
      seen = (@predecessor_set ||= Set(State).new.compare_by_identity)
      @predecessors << prev_state if seen.add?(prev_state)
    end
  end
end
