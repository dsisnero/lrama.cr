require "./digraph"
require "./states/canonical"
require "./pslr_state_compatibility"

module Lrama
  class States
    include Tracer::Duration

    # Native library validation raises; CLI converts this to failure status 1.
    class ConflictError < Exception
    end

    getter grammar : Grammar
    getter states : Array(State)
    getter pslr_lexical_inadequacies : Array(PslrLexicalInadequacy)
    getter lexical_tie_candidates : Array(Tuple(String, String))
    getter scanner_accepts : ScannerAccepts?
    getter pslr_used_lex_prec_indices : Set(Int32)

    @nterm_transitions : Array(State::Action::Goto)?

    def initialize(@grammar : Grammar, @tracer : Tracer = Tracer.new)
      @bitmap_to_terms_cache = {} of Array(Int32) => Array(Grammar::Symbol)
      @states = [] of State
      @pslr_lexical_inadequacies = [] of PslrLexicalInadequacy
      @lexical_tie_candidates = [] of Tuple(String, String)
      @scanner_accepts = nil
      @pslr_used_lex_prec_indices = Set(Int32).new
      @direct_read_sets = {} of State::Action::Goto => Bitmap::Bitmap
      @reads_relation = {} of State::Action::Goto => Array(State::Action::Goto)
      @read_sets = {} of State::Action::Goto => Bitmap::Bitmap
      @includes_relation = {} of State::Action::Goto => Array(State::Action::Goto)
      @lookback_relation = {} of Int32 => Hash(Int32, Array(State::Action::Goto))
      @follow_sets = {} of State::Action::Goto => Bitmap::Bitmap
      @la = {} of Int32 => Hash(Int32, Bitmap::Bitmap)
    end

    def compute
      report_duration(:compute_lr0_states) { compute_lr0_states }
      report_duration(:compute_look_ahead_sets) { compute_look_ahead_sets }
      report_duration(:compute_conflicts) { compute_conflicts(:lalr) }
      report_duration(:compute_on_error_reduce) { compute_on_error_reduce }
      report_duration(:compute_default_reduction) { compute_default_reduction }
    end

    def compute_ielr
      compute_split_states(pslr: false)
    end

    def compute_pslr
      if @grammar.define["pslr.canonical"]? == "true"
        compute_canonical_pslr
        return
      end
      compute_split_states(pslr: true)
    end

    private def compute_split_states(pslr : Bool)
      report_duration(:clear_conflicts) { clear_conflicts }
      report_duration(:compute_predecessors) { compute_predecessors }
      report_duration(:compute_follow_kernel_items) { compute_follow_kernel_items }
      always_follows = report_duration(:compute_always_follows) { compute_always_follows }
      report_duration(:compute_goto_follows) { compute_goto_follows(always_follows) }
      annotate_pslr_lexical_inadequacies if pslr
      report_duration(:compute_inadequacy_annotations) { compute_inadequacy_annotations }
      states_count_before_split = @states.size
      report_duration(:split_states) { split_states }
      finalize_pslr_lexical_inadequacies if pslr
      if pslr || @states.size != states_count_before_split
        @nterm_transitions = nil
        report_duration(:clear_look_ahead_sets) { clear_look_ahead_sets }
        report_duration(:compute_look_ahead_sets) { compute_look_ahead_sets(all_states: pslr) }
      end
      lr_type = pslr ? :pslr : :ielr
      report_duration(:compute_conflicts) { compute_conflicts(lr_type) }
      report_duration(:compute_on_error_reduce) { compute_on_error_reduce }
      report_duration(:compute_default_reduction) { compute_default_reduction }
      if pslr
        compute_lexical_tie_candidates
        @scanner_accepts = ScannerAccepts.build(@grammar, self)
      else
        @scanner_accepts = nil
      end
    end

    def states_count
      @states.size
    end

    def sr_conflicts_count
      @states.sum(&.sr_conflicts_count)
    end

    def rr_conflicts_count
      @states.sum(&.rr_conflicts_count)
    end

    def validate!(logger : Logger) : Nil
      validate_conflicts_within_threshold!(logger)
      validate_pslr_lexical_inadequacies!(logger)
    end

    # Structural reachability after parser precedence has removed shifts. Gotos
    # are retained conservatively; this does not claim token-language reachability.
    def reachable_state_ids : Set(Int32)
      seen = Set{0}
      pending = [@states.first]
      index = 0
      while index < pending.size
        state = pending[index]
        index += 1
        transitions = state.selected_term_transitions.map(&.to_state) + state.nterm_transitions.map(&.to_state)
        transitions.each { |target| pending << target if seen.add?(target.id) }
      end
      seen
    end

    private def validate_pslr_lexical_inadequacies!(logger : Logger) : Nil
      return unless pslr_defined?
      # Pair witnesses guide splitting; complete scanner-prefix resolution is
      # authoritative for generation diagnostics.
      accepts = @scanner_accepts
      return unless accepts
      conflicts = accepts.conflicts
      return if conflicts.empty?
      @pslr_lexical_inadequacies.each do |inadequacy|
        next unless inadequacy.unresolved?
        next unless conflicts.any? { |conflict| inadequacy.split_state_ids.includes?(conflict.state_id) }
        logger.error("unresolved PSLR lexical conflict: #{inadequacy.description}")
      end
      conflicts.each do |conflict|
        logger.error("unresolved PSLR scanner conflict: #{scanner_conflict_description(conflict)}")
      end
      raise ConflictError.new("Unresolved PSLR lexical conflicts")
    end

    private def scanner_conflict_description(conflict : ScannerAccepts::Conflict) : String
      shorter = conflict.shorter.empty? ? "(none)" : "[#{conflict.shorter.join(", ")}]"
      longer = conflict.longer.empty? ? "(none)" : "[#{conflict.longer.join(", ")}]"
      selected = conflict.shorter_token || "(none)"
      "State #{conflict.state_id}: shorter #{shorter}, selected #{selected}, " \
      "longer #{longer} at scanner state #{conflict.scanner_state}"
    end

    private def validate_conflicts_within_threshold!(logger : Logger) : Nil
      return if conflicts_within_threshold?(logger)
      raise ConflictError.new("Conflict counts do not match %expect")
    end

    private def conflicts_within_threshold?(logger : Logger) : Bool
      return true unless @grammar.expect
      sr_valid = sr_conflicts_within_threshold?(logger)
      rr_valid = rr_conflicts_within_threshold?(logger)
      sr_valid && rr_valid
    end

    private def sr_conflicts_within_threshold?(logger : Logger) : Bool
      count = sr_conflicts_count
      return true if @grammar.expect == count
      logger.error("shift/reduce conflicts: #{count} found, #{@grammar.expect} expected")
      false
    end

    private def rr_conflicts_within_threshold?(logger : Logger, expected : Int32 = 0) : Bool
      count = rr_conflicts_count
      return true if expected == count
      logger.error("reduce/reduce conflicts: #{count} found, #{expected} expected")
      false
    end

    def symbols
      @grammar.symbols
    end

    def terms
      @grammar.terms
    end

    def nterms
      @grammar.nterms
    end

    def rules
      @grammar.rules
    end

    def eof_symbol
      @grammar.eof_symbol!
    end

    def precedences
      @grammar.precedences
    end

    def ielr_defined?
      @grammar.ielr_defined?
    end

    def pslr_defined?
      @grammar.pslr_defined?
    end

    def lexer_spec : LexerSpec?
      @grammar.lexer_spec
    end

    def lexer_token_pattern_count : Int32
      @grammar.lexer_spec.try(&.token_patterns.size) || @grammar.terms.size
    end

    def reads_relation
      @reads_relation
    end

    def includes_relation
      @includes_relation
    end

    def lookback_relation
      @lookback_relation
    end

    def direct_read_sets
      @direct_read_sets.transform_values { |bitmap| bitmap_to_terms(bitmap) }
    end

    def read_sets
      @read_sets.transform_values { |bitmap| bitmap_to_terms(bitmap) }
    end

    def follow_sets
      @follow_sets.transform_values { |bitmap| bitmap_to_terms(bitmap) }
    end

    def la
      @la.transform_values do |second_hash|
        second_hash.transform_values { |bitmap| bitmap_to_terms(bitmap) }
      end
    end

    def compute_la_sources_for_conflicted_states
      reflexive = {} of State::Action::Goto => Array(State::Action::Goto)
      @states.each do |state|
        state.nterm_transitions.each do |goto|
          reflexive[goto] = [goto]
        end
      end

      read_sets = Digraph(State::Action::Goto, Array(State::Action::Goto)).new(nterm_transitions, @reads_relation, reflexive).compute
      follow_sets = Digraph(State::Action::Goto, Array(State::Action::Goto)).new(nterm_transitions, @includes_relation, read_sets).compute

      @states.select(&.has_conflicts?).each do |state|
        lookback_relation_on_state = @lookback_relation[state.id]?
        next unless lookback_relation_on_state
        @grammar.rules.each do |rule|
          rule_id = rule.id || 0
          ary = lookback_relation_on_state[rule_id]?
          next unless ary

          sources = {} of Grammar::Symbol => Array(State::Action::Goto)
          ary.each do |goto|
            source = follow_sets[goto]?
            next unless source

            source.each do |goto2|
              tokens = direct_read_sets[goto2]?
              next unless tokens
              tokens.each do |token|
                sources[token] ||= [] of State::Action::Goto
                sources[token] |= [goto2]
              end
            end
          end

          state.set_look_ahead_sources(rule, sources)
        end
      end
    end

    private def create_state(
      accessing_symbol : Grammar::Symbol,
      kernels : Array(State::Item),
      states_created : Hash(Array(State::Item), State),
    )
      if existing = states_created[kernels]?
        return {existing, false}
      end

      state = State.new(@states.size, accessing_symbol, kernels)
      @states << state
      states_created[kernels] = state
      {state, true}
    end

    private def setup_state(state : State)
      closure = [] of State::Item
      queued = {} of Int32 => Bool
      items = state.kernels.dup

      items.each do |item|
        queued[item.rule_id] = true if item.position == 0
      end

      while item = items.shift?
        if (sym = item.next_sym) && sym.nterm?
          @grammar.find_rules_by_symbol!(sym).each do |rule|
            rule_id = rule.id || raise "Rule id missing"
            next if queued[rule_id]?
            new_item = State::Item.new(rule, 0)
            closure << new_item
            items << new_item
            queued[new_item.rule_id] = true
          end
        end
      end

      closure.sort_by!(&.rule_id)
      state.closure = closure

      @tracer.trace_closure(state)
      state.compute_transitions_and_reduces
    end

    private def enqueue_state(queue : Array(State), state : State)
      @tracer.trace_state_list_append(@states.size, state)
      queue << state
    end

    private def compute_lr0_states
      @nterm_transitions = nil
      queue = [] of State
      states_created = {} of Array(State::Item) => State

      start_rule = @grammar.rules.first?
      raise "No rules available to build states" unless start_rule
      start_symbol = @grammar.symbols.first?
      raise "No symbols available to build states" unless start_symbol

      state, _ = create_state(start_symbol, [State::Item.new(start_rule, 0)], states_created)
      enqueue_state(queue, state)

      while state = queue.shift?
        @tracer.trace_state(state)
        setup_state(state)

        state._transitions.each do |next_sym, to_items|
          new_state, created = create_state(next_sym, to_items, states_created)
          state.set_items_to_state(to_items, new_state)
          state.set_lane_items(next_sym, new_state)
          enqueue_state(queue, new_state) if created
        end
      end
    end

    private def nterm_transitions
      @nterm_transitions ||= @states.flat_map(&.nterm_transitions)
    end

    private def compute_look_ahead_sets(all_states : Bool = false)
      compute_direct_read_sets
      compute_reads_relation
      compute_read_sets
      compute_includes_and_lookback_relations
      compute_follow_sets
      compute_la(all_states)
    end

    private def compute_direct_read_sets
      @states.each do |state|
        state.nterm_transitions.each do |goto|
          terms = goto.to_state.term_transitions.map { |shift| shift.next_sym.number || 0 }
          @direct_read_sets[goto] = Bitmap.from_array(terms)
        end
      end
    end

    private def compute_reads_relation
      @states.each do |state|
        state.nterm_transitions.each do |goto|
          goto.to_state.nterm_transitions.each do |goto2|
            next unless goto2.next_sym.nullable == true
            @reads_relation[goto] ||= [] of State::Action::Goto
            @reads_relation[goto] << goto2
          end
        end
      end
    end

    private def compute_read_sets
      base = nterm_transitions.to_h do |goto|
        {goto, @direct_read_sets[goto]? || Bitmap.from_array([] of Int32)}
      end
      @read_sets = Digraph(State::Action::Goto, Bitmap::Bitmap).new(nterm_transitions, @reads_relation, base).compute
    end

    private def compute_includes_and_lookback_relations
      @states.each do |state|
        state.nterm_transitions.each do |goto|
          @grammar.find_rules_by_symbol!(goto.next_sym).each do |rule|
            includes = [] of State::Action::Goto
            current = state
            rule.rhs!.each do |symbol|
              step = current.transitions_by_symbol_number[symbol.number]?
              raise "Can not transit by #{symbol} #{current}" unless step
              includes.clear unless symbol.nullable
              includes << step if step.is_a?(State::Action::Goto)
              current = step.to_state
            end
            @lookback_relation[current.id] ||= {} of Int32 => Array(State::Action::Goto)
            (@lookback_relation[current.id][rule.id || 0] ||= [] of State::Action::Goto) << goto
            includes.reverse_each do |key|
              (@includes_relation[key] ||= [] of State::Action::Goto) << goto
            end
          end
        end
      end
    end

    private def compute_follow_sets
      base = nterm_transitions.to_h do |goto|
        {goto, @read_sets[goto]? || Bitmap.from_array([] of Int32)}
      end
      @follow_sets = Digraph(State::Action::Goto, Bitmap::Bitmap).new(nterm_transitions, @includes_relation, base).compute
    end

    private def compute_la(all_states : Bool = false)
      rules_by_id = rules.to_h { |rule| {rule.id, rule} }
      @states.each do |state|
        lookbacks = @lookback_relation[state.id]?
        next unless lookbacks
        needs_look_ahead = all_states || !(state.reduces.size == 1 && state.term_transitions.empty?)
        lookbacks.each do |rule_id, gotos|
          look_ahead = Bitmap::Bitmap.new
          gotos.each do |goto|
            follows = @follow_sets[goto]?
            next unless follows
            next if follows.empty?
            look_ahead |= follows
          end
          next if look_ahead.empty?
          state_la = @la[state.id] ||= {} of Int32 => Bitmap::Bitmap
          state_la[rule_id] ||= Bitmap::Bitmap.new
          state_la[rule_id] |= look_ahead
          next unless needs_look_ahead
          state.set_look_ahead(rules_by_id[rule_id], bitmap_to_terms(state_la[rule_id]))
        end
      end
    end

    private def bitmap_to_terms(bit : Bitmap::Bitmap)
      # Sorted positions snapshot the mutable Set key. Cached arrays stay private:
      # each projection/reduction owns its writable array, but shares Symbols.
      positions = Bitmap.to_array(bit)
      cached = @bitmap_to_terms_cache[positions] ||= positions.map do |number|
        @grammar.find_symbol_by_number!(number)
      end
      cached.dup
    end

    private def compute_conflicts(lr_type : Symbol)
      compute_shift_reduce_conflicts(lr_type)
      compute_reduce_reduce_conflicts
    end

    private def compute_shift_reduce_conflicts(lr_type : Symbol)
      @states.each do |state|
        reduces = state.reduces.sort_by { |reduce| reduce.rule.id || -1 }
        state.term_transitions.each do |shift|
          reduces.each do |reduce|
            break if shift.not_selected
            sym = shift.next_sym
            next unless reduce.look_ahead.try(&.includes?(sym))

            shift_prec = sym.precedence
            reduce_prec = reduce.item.rule.precedence

            unless shift_prec && reduce_prec
              state.conflicts << State::ShiftReduceConflict.new([sym], shift, reduce)
              next
            end

            case
            when shift_prec < reduce_prec
              resolved = State::ResolvedConflict.new(state, sym, reduce, :reduce, false)
              state.resolved_conflicts << resolved
              shift.not_selected = true
              mark_precedences_used(lr_type, shift_prec, reduce_prec, resolved)
            when shift_prec > reduce_prec
              resolved = State::ResolvedConflict.new(state, sym, reduce, :shift, false)
              state.resolved_conflicts << resolved
              reduce.add_not_selected_symbol(sym)
              mark_precedences_used(lr_type, shift_prec, reduce_prec, resolved)
            else
              case sym.precedence.try(&.type)
              when :precedence
                state.conflicts << State::ShiftReduceConflict.new([sym], shift, reduce)
              when :right
                resolved = State::ResolvedConflict.new(state, sym, reduce, :shift, true)
                state.resolved_conflicts << resolved
                reduce.add_not_selected_symbol(sym)
                mark_precedences_used(lr_type, shift_prec, reduce_prec, resolved)
              when :left
                resolved = State::ResolvedConflict.new(state, sym, reduce, :reduce, true)
                state.resolved_conflicts << resolved
                shift.not_selected = true
                mark_precedences_used(lr_type, shift_prec, reduce_prec, resolved)
              when :nonassoc
                resolved = State::ResolvedConflict.new(state, sym, reduce, :error, false)
                state.resolved_conflicts << resolved
                shift.not_selected = true
                reduce.add_not_selected_symbol(sym)
                mark_precedences_used(lr_type, shift_prec, reduce_prec, resolved)
              else
                raise "Unknown precedence type. #{sym}"
              end
            end
          end
        end
        discard_resolved_shift_conflicts(state)
      end
    end

    private def discard_resolved_shift_conflicts(state : State)
      state.conflicts.reject! do |conflict|
        conflict.is_a?(State::ShiftReduceConflict) && conflict.shift.not_selected
      end
    end

    private def mark_precedences_used(
      lr_type : Symbol,
      shift_prec : Grammar::Precedence,
      reduce_prec : Grammar::Precedence,
      resolved_conflict : State::ResolvedConflict,
    )
      case lr_type
      when :lalr
        shift_prec.mark_used_by_lalr(resolved_conflict)
        reduce_prec.mark_used_by_lalr(resolved_conflict)
      when :ielr, :pslr
        shift_prec.mark_used_by_ielr(resolved_conflict)
        reduce_prec.mark_used_by_ielr(resolved_conflict)
      end
    end

    private def compute_reduce_reduce_conflicts
      @states.each do |state|
        reduces = state.reduces
        (0...reduces.size).each do |i|
          (i + 1...reduces.size).each do |j|
            reduce1 = reduces[i]
            reduce2 = reduces[j]
            la1 = reduce1.look_ahead
            la2 = reduce2.look_ahead
            next unless la1 && la2
            intersection = reduce1.selected_look_ahead & reduce2.selected_look_ahead
            next if intersection.empty?
            state.conflicts << State::ReduceReduceConflict.new(intersection, reduce1, reduce2)
          end
        end
      end
    end

    private def compute_on_error_reduce
      @states.each do |state|
        candidates = [] of Tuple(Grammar::Rule, Int32)
        state.reduces.each do |reduce|
          rule = reduce.rule
          lhs = rule.lhs
          next unless lhs
          priority = lhs.on_error_reduce_priority
          next unless priority
          candidates << {rule, priority}
        end
        if candidates.empty?
          state.on_error_reduce_rule = nil
          next
        end
        max_priority = candidates.max_by { |candidate| candidate[1] }[1]
        winners = candidates.select { |candidate| candidate[1] == max_priority }
        state.on_error_reduce_rule = winners.size == 1 ? winners.first[0] : nil
      end
    end

    private def compute_default_reduction
      @states.each do |state|
        next if state.reduces.empty?
        next unless state.conflicts.empty?
        next if state.term_transitions.map(&.next_sym).includes?(@grammar.error_symbol!)
        candidates = state.reduces.map do |reduce|
          {reduce.rule, reduce.rule.id || 0, (reduce.look_ahead || [] of Grammar::Symbol).size}
        end
        selected = candidates.min_by do |entry|
          count = entry[2]
          {-count, entry[1]}
        end
        state.default_reduction_rule = selected[0]
      end
    end

    private def clear_conflicts
      @states.each(&.clear_conflicts)
    end

    private def compute_predecessors
      @states.each do |state|
        state.transitions.each do |transition|
          transition.to_state.append_predecessor(state)
        end
      end
    end

    private def compute_follow_kernel_items
      set = nterm_transitions
      relation = compute_goto_internal_relation
      base_function = compute_goto_bitmaps
      Digraph(State::Action::Goto, Bitmap::Bitmap).new(set, relation, base_function).compute.each do |goto, follow_kernel_items|
        state = goto.from_state
        bools = Bitmap.to_bool_array(follow_kernel_items, state.kernels.size)
        state.follow_kernel_items[goto] = state.kernels.map_with_index do |kernel, index|
          {kernel, bools[index]}
        end.to_h
      end
    end

    private def compute_goto_internal_relation
      relations = {} of State::Action::Goto => Array(State::Action::Goto)
      @states.each do |state|
        state.nterm_transitions.each do |goto|
          relations[goto] = state.internal_dependencies(goto)
        end
      end
      relations
    end

    private def compute_goto_bitmaps
      nterm_transitions.map do |goto|
        bools = goto.from_state.kernels.map_with_index do |kernel, index|
          index if kernel.next_sym == goto.next_sym && kernel.symbols_after_transition.all?(&.nullable)
        end.compact
        {goto, Bitmap.from_array(bools)}
      end.to_h
    end

    private def compute_always_follows : Hash(State::Action::Goto, Bitmap::Bitmap)
      set = nterm_transitions
      relation = compute_goto_successor_or_internal_relation
      base_function = compute_transition_bitmaps
      bitmaps = Digraph(State::Action::Goto, Bitmap::Bitmap).new(set, relation, base_function).compute
      bitmaps.each do |goto, always_follows|
        goto.from_state.always_follows[goto] = bitmap_to_terms(always_follows)
      end
      bitmaps
    end

    private def compute_goto_successor_or_internal_relation
      relations = {} of State::Action::Goto => Array(State::Action::Goto)
      @states.each do |state|
        state.nterm_transitions.each do |goto|
          relations[goto] = state.successor_dependencies(goto) + state.internal_dependencies(goto)
        end
      end
      relations
    end

    private def compute_transition_bitmaps
      nterm_transitions.map do |goto|
        terms = goto.to_state.term_transitions.map { |shift| shift.next_sym.number || 0 }
        {goto, Bitmap.from_array(terms)}
      end.to_h
    end

    private def compute_goto_follows(always_follows : Hash(State::Action::Goto, Bitmap::Bitmap))
      set = nterm_transitions
      relation = compute_goto_internal_or_predecessor_dependencies
      # Digraph unions replace result Sets, leaving this first-pass map intact.
      Digraph(State::Action::Goto, Bitmap::Bitmap).new(set, relation, always_follows).compute.each do |goto, goto_follows|
        goto.from_state.goto_follows[goto] = bitmap_to_terms(goto_follows)
      end
    end

    private def compute_goto_internal_or_predecessor_dependencies
      relations = {} of State::Action::Goto => Array(State::Action::Goto)
      # Origins are valid only until splitting changes predecessor relationships.
      cache = State::ItemOriginsCache.new
      @states.each do |state|
        state.nterm_transitions.each do |goto|
          relations[goto] = state.internal_dependencies(goto) + state.predecessor_dependencies(goto, cache)
        end
      end
      relations
    end

    private def split_states
      @states.each do |state|
        state.transitions.each do |transition|
          compute_state(state, transition, transition.to_state)
        end
      end
      @nterm_transitions = nil
    end

    # ameba:disable Metrics/CyclomaticComplexity
    private def annotate_pslr_lexical_inadequacies
      @pslr_lexical_inadequacies = [] of PslrLexicalInadequacy
      @pslr_used_lex_prec_indices = Set(Int32).new
      spec = @grammar.lexer_spec
      return unless spec
      checker = PslrStateCompatibility.new(@grammar, @states)
      @states.each(&.lexical_scanner_compatibility=(checker))
      analyzer = LexicalConflictAnalyzer.new(spec)
      conflicts = analyzer.analyze
      @pslr_used_lex_prec_indices = analyzer.used_precedence_indices
      return if conflicts.empty?

      symbols = {} of String => Grammar::Symbol
      names_by_number = {} of Int32 => String
      @grammar.terms.each do |term|
        symbols[term.name] = term
        symbols[term.display_name] = term
        if alias_name = term.alias_name
          symbols[alias_name] = term
        end
        if number = term.number
          names_by_number[number] = term.name
        end
      end

      resolved = [] of Tuple(LexicalConflict, Grammar::Symbol, Grammar::Symbol, Int32, Int32)
      groups = {} of Tuple(String, String) => {Int32, Int32, Array(LexicalConflict)}
      conflicts.each do |conflict|
        left = symbols[conflict.left]?
        right = symbols[conflict.right]?
        next unless left && right
        left_number = left.number
        right_number = right.number
        next unless left_number && right_number
        if conflict.left <= conflict.right
          left_name, right_name, left_value, right_value = conflict.left, conflict.right, left_number, right_number
        else
          left_name, right_name, left_value, right_value = conflict.right, conflict.left, right_number, left_number
        end
        key = {left_name, right_name}
        entry = groups[key] ||= {left_value, right_value, [] of LexicalConflict}
        entry[2] << conflict
        resolved << {conflict, left, right, left_number, right_number}
      end
      return if resolved.empty?

      bindings = groups.map do |key, entry|
        LexicalConflictBinding.new(key[0], key[1], entry[0], entry[1], entry[2])
      end
      @states.each(&.lexical_conflict_bindings=(bindings))

      @states.each do |state|
        actions = lexical_acceptance_actions(state)
        next if actions.empty?
        profile_tokens = actions.keys.compact_map { |number| names_by_number[number]? }
        profile_tokens.uniq!
        profile_tokens.sort!
        # Carry every accepted token, including sources which gain a scanner
        # rival only through lexical ties. Compare complete profiles per origin.
        actions.each do |number, token_actions|
          token = @grammar.symbols[number]
          state.annotate_lexical_acceptance(token, token_actions)
        end
        resolved.each do |conflict, _, _, left_number, right_number|
          left_actions = actions[left_number]?
          right_actions = actions[right_number]?
          next unless left_actions || right_actions
          if left_actions && right_actions
            inadequacy = PslrLexicalInadequacy.new(state.id, conflict)
            inadequacy.profile_tokens = profile_tokens.dup
            @pslr_lexical_inadequacies << inadequacy
          end
        end
      end
    end

    private def lexical_acceptance_actions(state : State) : Hash(Int32, Array(State::Action::Shift | State::Action::Reduce))
      result = {} of Int32 => Array(State::Action::Shift | State::Action::Reduce)
      state.term_transitions.each do |shift|
        if number = shift.next_sym.number
          (result[number] ||= [] of State::Action::Shift | State::Action::Reduce) << shift
        end
      end
      state.reduces.each do |reduce|
        state.acceptable_reduce_lookahead(reduce).each do |token|
          if number = token.number
            (result[number] ||= [] of State::Action::Shift | State::Action::Reduce) << reduce
          end
        end
      end
      result
    end

    private def compute_lexical_tie_candidates
      @lexical_tie_candidates = [] of Tuple(String, String)
      spec = @grammar.lexer_spec
      return unless spec
      conflicts = LexicalConflictAnalyzer.new(spec).analyze
      return if conflicts.empty?

      symbols = {} of String => Grammar::Symbol
      @grammar.terms.each do |term|
        symbols[term.name] = term
        symbols[term.display_name] = term
        if alias_name = term.alias_name
          symbols[alias_name] = term
        end
      end
      candidate_pairs = [] of Tuple(String, String)
      conflicts.each do |conflict|
        left = symbols[conflict.left]?
        right = symbols[conflict.right]?
        next unless left && right
        left_number = left.number
        right_number = right.number
        next unless left_number && right_number
        names = conflict.left <= conflict.right ? {conflict.left, conflict.right} : {conflict.right, conflict.left}
        next if candidate_pairs.includes?(names)
        one_sided = @states.any? do |state|
          accepted = state_acceptable_token_numbers(state)
          accepted.includes?(left_number) ^ accepted.includes?(right_number)
        end
        candidate_pairs << names if one_sided
      end
      ties = PslrLexicalTies.new(spec)
      candidate_pairs.select! do |pair|
        !ties.tied?(pair[0], pair[1]) && !ties.no_tie?(pair[0], pair[1])
      end
      candidate_pairs.sort!
      @lexical_tie_candidates = candidate_pairs
    end

    private def state_acceptable_token_numbers(state : State) : Set(Int32)
      result = Set(Int32).new
      state.selected_term_transitions.each do |shift|
        if number = shift.next_sym.number
          result.add(number)
        end
      end
      state.reduces.each do |reduce|
        state.acceptable_reduce_lookahead(reduce).each do |token|
          if number = token.number
            result.add(number)
          end
        end
      end
      state.resolved_conflicts.each do |conflict|
        next unless conflict.which == :error
        if number = conflict.symbol.number
          result.delete(number)
        end
      end
      result
    end

    private def lexical_declaration_applies?(
      left_operand : String,
      right_operand : String,
      pair_left : String,
      pair_right : String,
      spec : LexerSpec,
    ) : Bool
      left_names = lexical_operand_names(left_operand, spec)
      right_names = lexical_operand_names(right_operand, spec)
      (left_names.includes?(pair_left) && right_names.includes?(pair_right)) ||
        (left_names.includes?(pair_right) && right_names.includes?(pair_left))
    end

    private def lexical_operand_names(name : String, spec : LexerSpec) : Array(String)
      if name == "yyall"
        @grammar.terms.map(&.name)
      elsif members = spec.symbol_sets[name]?
        members
      else
        [name]
      end
    end

    private def finalize_pslr_lexical_inadequacies
      return if @pslr_lexical_inadequacies.empty?
      by_id = {} of Int32 => State
      @states.each { |state| by_id[state.id] = state }
      @pslr_lexical_inadequacies.each do |inadequacy|
        state = by_id[inadequacy.state_id]?
        next unless state
        ids = state.ielr_isocores.map(&.id)
        ids.sort!
        inadequacy.split_state_ids = ids
      end
    end

    private def compute_inadequacy_annotations
      @states.each(&.annotate_manifestation)

      queue = @states.reject(&.annotation_list.empty?)
      queued = queue.map(&.id).to_set
      propagated = {} of State::InadequacyAnnotation => State::InadequacyAnnotation::ContributionMatrix
      indexes = State::AnnotationIndexes.new
      while current = queue.shift?
        queued.delete(current.id)
        annotations = current.annotation_list.select do |entry|
          matrix = entry.contribution_matrix
          next false if propagated[entry]? == matrix
          propagated[entry] = matrix.transform_values { |bits| bits.try(&.dup) }
          true
        end
        current.predecessors.each do |predecessor|
          changed = current.annotate_predecessor(predecessor, annotations, indexes)
          queue << predecessor if changed && queued.add?(predecessor.id)
        end
      end
    end

    private def merge_lookaheads(state : State, filtered_lookaheads : Hash(State::Item, Array(Grammar::Symbol)))
      return if state.kernels.all? { |item| (filtered_lookaheads[item] - state.item_lookahead_set[item]).empty? }

      state.item_lookahead_set = state.item_lookahead_set.merge(filtered_lookaheads) do |_item, existing, added|
        existing | added
      end
      state.transitions.each do |transition|
        break unless transition.to_state.lookaheads_recomputed?
        compute_state(state, transition, transition.to_state)
      end
    end

    private def compute_state(state : State, transition : State::Transition, next_state : State)
      if next_state.lalr_isocore.annotation_list.empty?
        unless next_state.lookaheads_recomputed?
          next_state.lookaheads_recomputed = true
          next_state.item_lookahead_set = next_state.kernels.to_h { |kernel| {kernel, [] of Grammar::Symbol} }
        end
        return
      end

      propagating_lookaheads = state.propagate_lookaheads(next_state)
      incoming = State::DominantContributions.new
      split_state = next_state.ielr_isocores.find { |candidate| candidate.compatible?(propagating_lookaheads, incoming) }

      if split_state.nil?
        split_state = next_state.lalr_isocore
        new_state = State.new(@states.size, split_state.accessing_symbol, split_state.kernels)
        new_state.closure = split_state.closure
        new_state.compute_transitions_and_reduces
        split_state.transitions.each do |transition_entry|
          new_state.set_items_to_state(transition_entry.to_items, transition_entry.to_state)
        end
        @states << new_state
        new_state.lalr_isocore = split_state
        split_state.ielr_isocores << new_state
        split_state.ielr_isocores.each do |state_entry|
          state_entry.ielr_isocores = split_state.ielr_isocores
        end
        new_state.lookaheads_recomputed = true
        new_state.item_lookahead_set = propagating_lookaheads
        state.update_transition(transition, new_state)
      elsif !split_state.lookaheads_recomputed?
        split_state.lookaheads_recomputed = true
        split_state.item_lookahead_set = propagating_lookaheads
      else
        merge_lookaheads(split_state, propagating_lookaheads)
        if state.items_to_state[transition.to_items].id != split_state.id
          state.update_transition(transition, split_state)
        end
      end
    end

    private def clear_look_ahead_sets
      @states.each do |state|
        state.reduces.each do |reduce|
          reduce.look_ahead = [] of Grammar::Symbol
          reduce.look_ahead_sources = {} of Grammar::Symbol => Array(State::Action::Goto)
        end
      end
      @direct_read_sets.clear
      @reads_relation.clear
      @read_sets.clear
      @includes_relation.clear
      @lookback_relation.clear
      @follow_sets.clear
      @la.clear
    end
  end
end
