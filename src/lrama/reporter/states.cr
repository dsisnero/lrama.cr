module Lrama
  class Reporter
    class States
      def initialize(
        @itemsets : Bool = false,
        @lookaheads : Bool = false,
        @solved : Bool = false,
        @counterexamples : Bool = false,
        @verbose : Bool = false,
        **_options,
      )
      end

      def report(io, states, ielr : Bool = false)
        cex = Counterexamples.new(states) if @counterexamples
        states.compute_la_sources_for_conflicted_states
        report_split_states(io, states.states) if ielr

        states.states.each do |state|
          report_state_header(io, state)
          report_items(io, state)
          report_conflicts(io, state)
          report_shifts(io, state)
          report_nonassoc_errors(io, state)
          report_reduces(io, state)
          report_nterm_transitions(io, state)
          report_conflict_resolutions(io, state) if @solved
          report_counterexamples(io, state, cex) if @counterexamples && state.has_conflicts?
          report_verbose_info(io, state, states) if @verbose
          io << "\n"
        end
        states.states
      end

      private def report_split_states(io, states)
        split_states = states.select(&.split_state?)
        return if split_states.empty?

        io << "Split States\n\n"
        split_states.each do |state|
          io << "    State #{state.id} is split from state #{state.lalr_isocore.id}\n"
        end
        io << "\n"
      end

      private def report_state_header(io, state)
        io << "State #{state.id}\n\n"
      end

      private def report_items(io, state)
        last_lhs = nil
        list = @itemsets ? state.items : state.kernels

        list.sort_by { |item| {item.rule_id, item.position} }.each do |item|
          next if Crg::Synthetic.rule?(item.rule)
          lhs = item.rule.lhs || raise "Rule lhs missing"
          rhs = item.rule.rhs!.map { |symbol| Crg::Synthetic.display_name(symbol) }.insert(item.position, "•").join(" ")
          rhs = "ε •" if item.empty_rule?
          label =
            if lhs == last_lhs
              " " * lhs.name.size + "|"
            else
              "#{lhs.name}:"
            end

          la = ""
          if @lookaheads && item.end_of_rule?
            reduce = state.find_reduce_by_item!(item)
            look_ahead = reduce.selected_look_ahead
            unless look_ahead.empty?
              la = "  [#{look_ahead.map { |symbol| display_name(symbol) }.join(", ")}]"
            end
          end

          last_lhs = lhs
          io << sprintf("%5i %s %s%s", item.rule_id, label, rhs, la) << "\n"
        end

        io << "\n"
      end

      private def report_conflicts(io, state)
        return if state.conflicts.empty?

        state.conflicts.each do |conflict|
          syms = conflict.symbols.map { |symbol| display_name(symbol) }
          io << "    Conflict on #{syms.join(", ")}. "

          case conflict
          when State::ShiftReduceConflict
            shift_lhs = conflict.reduce.item.rule.lhs || raise "Rule lhs missing"
            io << "shift/reduce(#{display_name(shift_lhs)})\n"
            sources = conflict.reduce.look_ahead_sources
            if sources
              conflict.symbols.each do |token|
                sources[token]?.try do |gotos|
                  gotos.each do |goto|
                    io << "      #{display_name(token)} comes from state #{goto.from_state.id} goto by #{display_name(goto.next_sym)}\n"
                  end
                end
              end
            end
          when State::ReduceReduceConflict
            reduce1_lhs = conflict.reduce1.item.rule.lhs || raise "Rule lhs missing"
            reduce2_lhs = conflict.reduce2.item.rule.lhs || raise "Rule lhs missing"
            io << "reduce(#{display_name(reduce1_lhs)})/reduce(#{display_name(reduce2_lhs)})\n"
            sources1 = conflict.reduce1.look_ahead_sources
            sources2 = conflict.reduce2.look_ahead_sources
            conflict.symbols.each do |token|
              if sources1
                sources1[token]?.try do |gotos|
                  gotos.each do |goto|
                    io << "      #{display_name(token)} comes from state #{goto.from_state.id} goto by #{display_name(goto.next_sym)}\n"
                  end
                end
              end
              if sources2
                sources2[token]?.try do |gotos|
                  gotos.each do |goto|
                    io << "      #{display_name(token)} comes from state #{goto.from_state.id} goto by #{display_name(goto.next_sym)}\n"
                  end
                end
              end
            end
          else
            raise "Unknown conflict type #{conflict.type}"
          end

          io << "\n"
        end

        io << "\n"
      end

      private def report_shifts(io, state)
        shifts = state.term_transitions.reject(&.not_selected)
        return if shifts.empty?

        max_len = shifts.max_of { |shift| Crg::Synthetic.display_name(shift.next_sym).size }
        shifts.each do |shift|
          io << "    #{Crg::Synthetic.display_name(shift.next_sym).ljust(max_len)}  shift, and go to state #{shift.to_state.id}\n"
        end

        io << "\n"
      end

      private def report_nonassoc_errors(io, state)
        errors = state.resolved_conflicts.select { |resolved| resolved.which == :error }.map { |resolved| display_name(resolved.symbol) }
        return if errors.empty?

        max_len = errors.max_of(&.size)
        errors.each do |name|
          io << "    #{name.ljust(max_len)}  error (nonassociative)\n"
        end

        io << "\n"
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def report_reduces(io, state)
        reduce_pairs = [] of Tuple(Lrama::Grammar::Symbol, State::Action::Reduce)
        state.non_default_reduces.each do |reduce|
          reduce.look_ahead.try do |terms|
            terms.each { |term| reduce_pairs << {term, reduce} }
          end
        end

        return if reduce_pairs.empty? && !state.default_reduction_rule

        pair_max = reduce_pairs.max_of? { |term, _| display_name(term).size } || 0
        default_len = state.default_reduction_rule ? "$default".size : 0
        max_len = {pair_max, default_len}.max

        reduce_pairs.sort_by { |term, _| term.number || 0 }.each do |term, reduce|
          rule = reduce.item.rule
          next if Crg::Synthetic.rule?(rule)
          lhs = rule.lhs || raise "Rule lhs missing"
          rule_id = rule.id || 0
          io << "    #{display_name(term).ljust(max_len)}  reduce using rule #{rule_id} (#{display_name(lhs)})\n"
        end

        if rule = state.default_reduction_rule
          label = "$default".ljust(max_len)
          if rule.initial_rule?
            io << "    #{label}  accept\n"
          elsif !Crg::Synthetic.rule?(rule)
            lhs = rule.lhs || raise "Rule lhs missing"
            rule_id = rule.id || 0
            io << "    #{label}  reduce using rule #{rule_id} (#{display_name(lhs)})\n"
          end
        end

        io << "\n"
      end

      private def report_nterm_transitions(io, state)
        return if state.nterm_transitions.empty?

        goto_transitions = state.nterm_transitions.reject { |goto| Crg::Synthetic.symbol?(goto.next_sym) }
        goto_transitions.sort_by! { |goto| goto.next_sym.number || 0 }
        return if goto_transitions.empty?
        max_len = goto_transitions.max_of(&.next_sym.name.size)
        goto_transitions.each do |goto|
          io << "    #{goto.next_sym.name.ljust(max_len)}  go to state #{goto.to_state.id}\n"
        end

        io << "\n"
      end

      private def report_conflict_resolutions(io, state)
        return if state.resolved_conflicts.empty?

        state.resolved_conflicts.each do |resolved|
          io << "    #{resolved.report_message}\n"
        end

        io << "\n"
      end

      private def report_counterexamples(io, state, cex)
        return unless cex

        examples = cex.compute(state)
        examples.each do |example|
          is_shift_reduce = example.type == :shift_reduce
          label0 = is_shift_reduce ? "shift/reduce" : "reduce/reduce"
          label1 = is_shift_reduce ? "Shift derivation" : "First Reduce derivation"
          label2 = is_shift_reduce ? "Reduce derivation" : "Second Reduce derivation"

          io << "    #{label0} conflict on token #{example.conflict_symbol.name}:\n"
          io << "        #{example.path1_item}\n"
          io << "        #{example.path2_item}\n"
          io << "      #{label1}\n"
          example.derivations1.render_strings_for_report.each do |str|
            io << "        #{str}\n"
          end
          io << "      #{label2}\n"
          example.derivations2.render_strings_for_report.each do |str|
            io << "        #{str}\n"
          end
        end
      end

      private def report_verbose_info(io, state, states)
        report_direct_read_sets(io, state, states)
        report_reads_relation(io, state, states)
        report_read_sets(io, state, states)
        report_includes_relation(io, state, states)
        report_lookback_relation(io, state, states)
        report_follow_sets(io, state, states)
        report_look_ahead_sets(io, state, states)
      end

      private def report_direct_read_sets(io, state, states)
        io << "  [Direct Read sets]\n"
        direct_read_sets = states.direct_read_sets
        state.nterm_transitions.each do |goto|
          terms = direct_read_sets[goto]?
          next if terms.nil? || terms.empty?

          str = terms.map(&.name).join(", ")
          io << "    read #{goto.next_sym.name}  shift #{str}\n"
        end
        io << "\n"
      end

      private def report_reads_relation(io, state, states)
        io << "  [Reads Relation]\n"
        state.nterm_transitions.each do |goto|
          gotos = states.reads_relation[goto]?
          next unless gotos
          gotos.each do |goto2|
            io << "    (State #{goto2.from_state.id}, #{goto2.next_sym.name})\n"
          end
        end
        io << "\n"
      end

      private def report_read_sets(io, state, states)
        io << "  [Read sets]\n"
        read_sets = states.read_sets
        state.nterm_transitions.each do |goto|
          terms = read_sets[goto]?
          next if terms.nil? || terms.empty?
          terms.each { |sym| io << "    #{sym.name}\n" }
        end
        io << "\n"
      end

      private def report_includes_relation(io, state, states)
        io << "  [Includes Relation]\n"
        state.nterm_transitions.each do |goto|
          gotos = states.includes_relation[goto]?
          next unless gotos
          gotos.each do |goto2|
            io << "    (State #{state.id}, #{goto.next_sym.name}) -> (State #{goto2.from_state.id}, #{goto2.next_sym.name})\n"
          end
        end
        io << "\n"
      end

      private def report_lookback_relation(io, state, states)
        io << "  [Lookback Relation]\n"
        states.rules.each do |rule|
          next if Crg::Synthetic.rule?(rule)
          rule_id = rule.id || 0
          gotos = states.lookback_relation.dig?(state.id, rule_id)
          next unless gotos
          gotos.each do |goto|
            io << "    (Rule: #{Crg::Synthetic.rule_name(rule)}) -> (State #{goto.from_state.id}, #{Crg::Synthetic.display_name(goto.next_sym)})\n"
          end
        end
        io << "\n"
      end

      private def report_follow_sets(io, state, states)
        io << "  [Follow sets]\n"
        follow_sets = states.follow_sets
        state.nterm_transitions.each do |goto|
          terms = follow_sets[goto]?
          next unless terms
          terms.each do |sym|
            io << "    #{goto.next_sym.name} -> #{sym.name}\n"
          end
        end
        io << "\n"
      end

      private def display_name(symbol : Lrama::Grammar::Symbol) : String
        Crg::Synthetic.display_name(symbol)
      end

      private def report_look_ahead_sets(io, state, states)
        io << "  [Look-Ahead Sets]\n"
        look_ahead_rules = [] of Tuple(Lrama::Grammar::Rule, Array(Lrama::Grammar::Symbol))
        states.rules.each do |rule|
          next if Crg::Synthetic.rule?(rule)
          rule_id = rule.id || 0
          syms = states.la.dig?(state.id, rule_id)
          next unless syms
          look_ahead_rules << {rule, syms}
        end

        return if look_ahead_rules.empty?

        symbols = look_ahead_rules.flat_map { |_, syms| syms }
        max_len = symbols.max_of(&.name.size)
        look_ahead_rules.each do |rule, syms|
          syms.each do |sym|
            lhs = rule.lhs || raise "Rule lhs missing"
            rule_id = rule.id || 0
            io << "    #{sym.name.ljust(max_len)}  reduce using rule #{rule_id} (#{lhs.name})\n"
          end
        end

        io << "\n"
      end
    end
  end
end
