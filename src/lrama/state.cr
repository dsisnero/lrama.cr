require "./state/action"
require "./state/inadequacy_annotation"
require "./state/reduce_reduce_conflict"
require "./state/resolved_conflict"
require "./state/shift_reduce_conflict"
require "./state/item"

module Lrama
  class State
    alias Transition = Action::Shift | Action::Goto
    alias AnnotationKey = Tuple(Int32, Grammar::Symbol, Array(InadequacyAnnotation::Action), InadequacyAnnotation::ContributionMatrix, Bool)
    alias AnnotationIndexes = Hash(Int32, Set(AnnotationKey))
    alias DominantContributions = Hash(InadequacyAnnotation, Array(InadequacyAnnotation::Action)?)
    alias ItemPair = Tuple(State, Item)
    alias ItemOriginsCache = Hash(ItemOriginKey, Array(ItemPair))

    # State identity is independent of its display ID; Items retain native value semantics.
    record ItemOriginKey, state : State, item : Item do
      def ==(other : self) : Bool
        state.same?(other.state) && item == other.item
      end

      def hash(hasher)
        {state.object_id, item.rule_id, item.position}.hash(hasher)
      end
    end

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
    getter on_error_reduce_rule : Grammar::Rule?
    getter annotation_list : Array(InadequacyAnnotation)
    property lexical_conflict_bindings : Array(LexicalConflictBinding) = [] of LexicalConflictBinding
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
    @kernel_indices : Hash(Item, Int32)?
    @dominant_contributions : DominantContributions?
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
      @on_error_reduce_rule = nil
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

    def on_error_reduce_rule=(rule : Grammar::Rule?)
      @on_error_reduce_rule = rule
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

    def acceptable_reduce_lookahead(reduce : Action::Reduce) : Array(Grammar::Symbol)
      not_selected = reduce.not_selected_symbols
      if lookahead = reduce.look_ahead
        tokens = lookahead - not_selected
        return tokens unless tokens.empty?
      end
      item = reduce.item
      if item.position == 0
        lhs = item.rule.lhs
        return [] of Grammar::Symbol unless lhs
        return goto_follow_set(lhs) - not_selected
      end
      lookahead_set = @item_lookahead_set || item_lookahead_set
      if tokens = lookahead_set[item]?
        return tokens - not_selected
      end
      [] of Grammar::Symbol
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
      @on_error_reduce_rule = nil
      term_transitions.each(&.clear_conflicts)
      reduces.each(&.clear_conflicts)
    end

    def split_state?
      lalr_isocore != self
    end

    def kernel_indices : Hash(Item, Int32)
      @kernel_indices ||= kernels.map_with_index { |kernel, index| {kernel, index} }.to_h
    end

    def propagate_lookaheads(next_state : State)
      filters = next_state.lookahead_set_filters
      next_state.kernels.to_h do |next_kernel|
        filter = filters[next_kernel]
        if filter.empty?
          {next_kernel, [] of Grammar::Symbol}
        else
          lookahead_sets =
            if next_kernel.position > 1
              kernel = kernels.find(&.predecessor_item_of?(next_kernel))
              item_lookahead_set[kernel]
            else
              goto_follow_set(next_kernel.rule.lhs || raise "Rule lhs missing")
            end
          {next_kernel, lookahead_sets & filter}
        end
      end
    end

    def compatible?(filtered_lookahead : Hash(Item, Array(Grammar::Symbol)), incoming_contributions : DominantContributions = DominantContributions.new) : Bool
      return true if !lookaheads_recomputed? || filtered_lookahead == item_lookahead_set

      return false unless lexical_compatible?(item_lookahead_set, filtered_lookahead)
      stored = (@dominant_contributions ||= DominantContributions.new)
      lalr_isocore.annotation_list.all? do |entry|
        next true if entry.lexical?
        current = stored.fetch(entry) do
          stored[entry] = entry.dominant_contribution(item_lookahead_set, kernels)
        end
        next true if current.nil?
        incoming = incoming_contributions.fetch(entry) do
          incoming_contributions[entry] = entry.dominant_contribution(filtered_lookahead, kernels)
        end
        incoming.nil? || current == incoming
      end
    end

    private def lexical_compatible?(
      current_lookaheads : Hash(Item, Array(Grammar::Symbol)),
      incoming_lookaheads : Hash(Item, Array(Grammar::Symbol)),
    ) : Bool
      bindings = lalr_isocore.lexical_conflict_bindings
      return true if bindings.empty?
      annotations = lalr_isocore.annotation_list
      bindings.each do |binding|
        origin_ids = [] of Int32
        annotations.each do |entry|
          next unless entry.lexical?
          number = entry.token.number
          next unless number == binding.left_number || number == binding.right_number
          origin_ids << entry.state.id unless origin_ids.includes?(entry.state.id)
        end
        next if origin_ids.empty?
        binding.conflicts.each do |conflict|
          origin_ids.each do |origin_id|
            current_left = lexical_accepted?(annotations, binding.left_number, origin_id, current_lookaheads)
            current_right = lexical_accepted?(annotations, binding.right_number, origin_id, current_lookaheads)
            incoming_left = lexical_accepted?(annotations, binding.left_number, origin_id, incoming_lookaheads)
            incoming_right = lexical_accepted?(annotations, binding.right_number, origin_id, incoming_lookaheads)
            current_selection = lexical_selected_match(binding, conflict, current_left, current_right)
            incoming_selection = lexical_selected_match(binding, conflict, incoming_left, incoming_right)
            next if current_selection.nil? || incoming_selection.nil?
            return false unless current_selection == incoming_selection
          end
        end
      end
      true
    end

    private def lexical_accepted?(
      annotations : Array(InadequacyAnnotation),
      token_number : Int32,
      origin_id : Int32,
      lookaheads : Hash(Item, Array(Grammar::Symbol)),
    ) : Bool
      annotations.any? do |entry|
        next false unless entry.lexical?
        next false unless entry.state.id == origin_id
        next false unless entry.token.number == token_number
        result = entry.dominant_contribution(lookaheads, lalr_isocore.kernels)
        !result.nil? && !result.empty?
      end
    end

    private def lexical_selected_match(
      binding : LexicalConflictBinding,
      conflict : LexicalConflict,
      left_accepted : Bool,
      right_accepted : Bool,
    ) : Int32?
      return if !left_accepted && !right_accepted
      return binding.left_number if left_accepted && !right_accepted
      return binding.right_number if right_accepted && !left_accepted
      if conflict.resolved? && (winner = conflict.winner)
        return binding.left_number if winner == binding.left_name
        return binding.right_number if winner == binding.right_name
      end
      -1
    end

    def lookahead_set_filters
      return lalr_isocore.lookahead_set_filters if split_state?
      @lookahead_set_filters ||= begin
        filters = kernels.to_h { |kernel| {kernel, [] of Grammar::Symbol} }
        annotation_list.each do |entry|
          entry.contribution_matrix.each_value do |contributions|
            next unless contributions
            contributions.each do |index|
              tokens = filters[kernels[index]]
              tokens << entry.token unless tokens.includes?(entry.token)
            end
          end
        end
        filters.each_value { |tokens| tokens.sort_by! { |token| token.number || raise "Symbol number missing" } }
        filters
      end
    end

    def inadequacy_list : Hash(Grammar::Symbol, Array(Action::Shift | Action::Reduce))
      cached = @inadequacy_list
      return cached if cached

      list = {} of Grammar::Symbol => Array(Action::Shift | Action::Reduce)
      term_transitions.each do |shift|
        list[shift.next_sym] ||= [] of Action::Shift | Action::Reduce
        list[shift.next_sym] << shift.dup
      end
      reduces.each do |reduce|
        lookahead = reduce.look_ahead
        next unless lookahead
        lookahead.each do |token|
          list[token] ||= [] of Action::Shift | Action::Reduce
          list[token] << reduce.dup
        end
      end

      result = list.select { |_, actions| actions.size > 1 }
      @inadequacy_list = result
      result
    end

    def annotate_manifestation
      inadequacy_list.each do |token, actions|
        matrix = InadequacyAnnotation::ContributionMatrix.new
        actions.each do |action|
          if action.is_a?(Action::Shift)
            matrix[action] = nil
          else
            rule = action.item.rule
            contributions = Bitmap::Bitmap.new
            if rule.empty_rule?
              lhs = lhs_contributions(rule.lhs || raise("Rule lhs missing"), token)
              kernels.each_with_index { |kernel, index| contributions << index if lhs[kernel]? }
            else
              kernels.each_with_index do |kernel, index|
                contributions << index if kernel.rule == rule && kernel.end_of_rule?
              end
            end
            matrix[action] = contributions
          end
        end
        @annotation_list << InadequacyAnnotation.new(self, token, actions, matrix)
      end
    end

    def annotate_lexical_acceptance(token : Grammar::Symbol, actions : Array(Action::Shift | Action::Reduce))
      return if actions.empty?
      matrix = InadequacyAnnotation::ContributionMatrix.new
      actions.each do |action|
        if action.is_a?(Action::Shift)
          matrix[action] = nil
        else
          rule = action.item.rule
          contributions = Bitmap::Bitmap.new
          if rule.empty_rule?
            lhs = lhs_contributions(rule.lhs || raise("Rule lhs missing"), token)
            if lhs.empty?
              matrix[action] = nil
              next
            end
            kernels.each_with_index { |kernel, index| contributions << index if lhs[kernel]? }
          else
            kernels.each_with_index do |kernel, index|
              contributions << index if kernel.rule == rule && kernel.end_of_rule?
            end
          end
          matrix[action] = contributions
        end
      end
      lexical_annotation = InadequacyAnnotation.new(self, token, actions, matrix, true)
      append_annotation_list([lexical_annotation])
    end

    def annotate_predecessor(predecessor : State, annotations : Array(InadequacyAnnotation) = annotation_list, indexes : AnnotationIndexes = AnnotationIndexes.new) : Bool
      always_contributions = {} of Grammar::Symbol => Hash(Item, Bool)
      propagating = [] of InadequacyAnnotation
      annotations.each do |entry|
        always_by_kernel = (always_contributions[entry.token] ||= {} of Item => Bool)
        matrix = InadequacyAnnotation::ContributionMatrix.new
        propagates = false
        entry.contribution_matrix.each do |action, contributions|
          if contributions.nil?
            matrix[action] = nil
            propagates = true if entry.lexical?
          elsif Bitmap.any?(contributions) do |index|
                  kernel = kernels[index]
                  kernel.position == 1 && always_by_kernel.fetch(kernel) do
                    always_by_kernel[kernel] = predecessor.lhs_contributions(kernel.rule.lhs || raise("Rule lhs missing"), entry.token).empty?
                  end
                end
            matrix[action] = nil
            propagates = true if entry.lexical?
          else
            bits = predecessor_contributions(predecessor, entry.token, contributions)
            propagates ||= !bits.empty?
            matrix[action] = bits
          end
        end
        next unless propagates
        propagating << InadequacyAnnotation.new(entry.state, entry.token, entry.actions, matrix, entry.lexical?)
      end
      predecessor.append_annotation_list(propagating, indexes)
    end

    private def predecessor_contributions(predecessor : State, token : Grammar::Symbol, contributions : Bitmap::Bitmap) : Bitmap::Bitmap
      bits = Bitmap::Bitmap.new
      predecessor.lane_items[self].each do |pred_kernel, kernel|
        next unless contributions.includes?(kernel_indices[kernel])
        if kernel.position == 1
          predecessor.lhs_contributions(kernel.rule.lhs || raise("Rule lhs missing"), token).each do |contributing_kernel, contributes|
            bits << predecessor.kernel_indices[contributing_kernel] if contributes
          end
        elsif index = predecessor.kernel_indices[pred_kernel]?
          bits << index if predecessor.item_lookahead_set[pred_kernel].includes?(token)
        end
      end
      bits
    end

    def append_annotation_list(propagating_list : Array(InadequacyAnnotation), indexes : AnnotationIndexes = AnnotationIndexes.new) : Bool
      return false if propagating_list.empty?
      keys = indexes[id] ||= annotation_list.map { |entry| annotation_key(entry) }.to_set
      appending = propagating_list.select { |entry| keys.add?(annotation_key(entry)) }
      @annotation_list.concat(appending)
      !appending.empty?
    end

    private def annotation_key(entry : InadequacyAnnotation) : AnnotationKey
      {entry.state.id, entry.token, entry.actions, entry.contribution_matrix, entry.lexical?}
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
      pending = [self] of State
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
      @dominant_contributions = nil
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

    def predecessor_dependencies(goto : Action::Goto, cache : ItemOriginsCache = ItemOriginsCache.new)
      state_items = [] of ItemPair
      @kernels.each do |kernel|
        next unless kernel.position > 0 && kernel.next_sym == goto.next_sym && kernel.symbols_after_transition.all?(&.nullable)
        state_items.concat(item_origins(kernel, cache))
      end

      state_items.compact_map do |state, item|
        state.transitions_by_symbol_number[item.rule.lhs.try(&.number)]?.as?(Action::Goto)
      end.uniq!
    end

    def item_origins(item : Item, cache : ItemOriginsCache) : Array(ItemPair)
      key = ItemOriginKey.new(self, item)
      stack = [key]
      while current_key = stack.last?
        state = current_key.state
        current = current_key.item
        if cache.has_key?(current_key)
          stack.pop
        elsif current.position == 0
          cache[current_key] = [{state, current}]
          stack.pop
        else
          predecessors = state.predecessors_with_item(current)
          pending = predecessors.compact_map do |predecessor, previous_item|
            previous = ItemOriginKey.new(predecessor, previous_item)
            previous unless cache.has_key?(previous)
          end
          if pending.empty?
            origins = [] of ItemPair
            predecessors.reverse_each do |predecessor, previous_item|
              origins.concat(cache[ItemOriginKey.new(predecessor, previous_item)])
            end
            cache[current_key] = origins.uniq! { |origin| ItemOriginKey.new(origin[0], origin[1]) }
            stack.pop
          else
            stack.concat(pending)
          end
        end
      end
      cache[key]
    end

    def append_predecessor(prev_state : State)
      seen = (@predecessor_set ||= Set(State).new.compare_by_identity)
      @predecessors << prev_state if seen.add?(prev_state)
    end
  end
end
