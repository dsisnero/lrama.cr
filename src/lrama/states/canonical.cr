require "../lr1_closure"

module Lrama
  class States
    alias CanonicalLookaheads = Lr1Closure::Lookaheads
    alias CanonicalKey = Lr1Closure::Signature

    # Unmerged LR(1), using the same native conflict resolution, scanner and
    # generated runtime as ordinary PSLR. Kernel identity includes lookaheads.
    def compute_canonical_pslr : Nil
      clear_look_ahead_sets
      initial = State::Item.new(@grammar.rules.first, 0)
      kernels = [{initial => [] of Grammar::Symbol}]
      @states = [State.new(0, @grammar.eof_symbol!, [initial])]
      ids = {Lr1Closure.signature(kernels.first) => 0}
      @nterm_transitions = nil
      @pslr_lexical_inadequacies.clear
      index = 0
      while index < @states.size
        state = @states[index]
        items = Lr1Closure.compute(@grammar, kernels[index])
        state.closure = items.keys.reject { |item| state.kernels.includes?(item) }
        state.compute_transitions_and_reduces
        state.item_lookahead_set = items
        state.reduces.each do |reduce|
          lookaheads = items[reduce.item]
          state.set_look_ahead(reduce.rule, lookaheads)
          (@la[state.id] ||= {} of Int32 => Bitmap::Bitmap)[reduce.rule.id || 0] = Bitmap.from_array(lookaheads.map { |term| Lr1Closure.number(term) })
        end
        state._transitions.each do |symbol, next_items|
          next_kernel = {} of State::Item => Array(Grammar::Symbol)
          items.each do |item, lookaheads|
            next unless item.next_sym == symbol
            next_item = item.new_by_next_position
            next_kernel[next_item] = ((next_kernel[next_item]? || [] of Grammar::Symbol) | lookaheads).sort_by! { |term| Lr1Closure.number(term) }
          end
          key = Lr1Closure.signature(next_kernel)
          unless target = ids[key]?
            target = @states.size
            ids[key] = target
            ordered = next_kernel.keys.sort_by! { |item| {item.rule_id, item.position} }
            @states << State.new(target, symbol, ordered)
            kernels << next_kernel
          end
          destination = @states[target]
          state.set_items_to_state(next_items, destination)
          state.set_lane_items(symbol, destination)
          destination.append_predecessor(state)
        end
        index += 1
      end
      compute_conflicts(:pslr)
      compute_on_error_reduce
      compute_default_reduction
      compute_lexical_tie_candidates
      @scanner_accepts = ScannerAccepts.build(@grammar, self)
      analyzer = LexicalConflictAnalyzer.new((@grammar.lexer_spec || raise "PSLR requires a scanner specification"))
      analyzer.analyze
      @pslr_used_lex_prec_indices = analyzer.used_precedence_indices
    end
  end
end
