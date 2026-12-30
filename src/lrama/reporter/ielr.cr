module Lrama
  class Reporter
    class Ielr
      alias Transition = Lrama::State::Action::Shift | Lrama::State::Action::Goto
      @incoming_transitions : Hash(Lrama::State, Array(Transition))?

      def initialize(ielr : Bool = false, **_options)
        @enabled = ielr
      end

      def report(io : IO, states : Lrama::States) : Nil
        return unless @enabled && states.ielr_defined?
        groups = isocore_groups(states)
        return if groups.empty?
        @incoming_transitions = build_incoming_transitions(states)
        token_names = states.terms.to_h { |term| {term.number || raise("Missing terminal number"), term.display_name} }
        io << "IELR Isocores\n\n"
        groups.each { |group| report_isocore_set(io, group, token_names, states) }
      ensure
        @incoming_transitions = nil
      end

      private def lalr_isocores_with_splits(states : Lrama::States)
        states.states.select { |state| !state.split_state? && state.ielr_isocores.size > 1 }
      end

      private def isocore_groups(states : Lrama::States)
        groups = [] of Array(Lrama::State)
        states.states_in_creation_order.each do |state|
          next if state.split_state? || state.ielr_isocores.size < 2
          group = state.ielr_isocores.select { |member| states.includes?(member) }
          groups << group.sort_by(&.id) if group.size > 1
        end
        groups
      end

      private def build_incoming_transitions(states : Lrama::States)
        index = Hash(Lrama::State, Array(Transition)).new { |hash, state| hash[state] = [] of Transition }
        states.states.each do |state|
          state.selected_transitions.each { |transition| index[transition.to_state] << transition }
        end
        index
      end

      private def report_isocore_set(io : IO, isocores : Array(Lrama::State), token_names : Hash(Int32, String), states : Lrama::States) : Nil
        core = isocores.first.lalr_isocore
        origin = states.includes?(core) ? "LALR state #{core.id}" : "omitted LALR state"
        io << "    Isocore of #{origin}: IELR states #{isocores.map(&.id).join(", ")}\n\n"
        report_incoming_transitions(io, isocores)
        report_item_lookahead_differences(io, isocores, token_names)
        report_dominant_contributions(io, isocores, states)
        io << '\n'
      end

      private def report_incoming_transitions(io : IO, isocores : Array(Lrama::State)) : Nil
        index = @incoming_transitions || raise "Missing IELR incoming transition index"
        io << "      Incoming transitions\n"
        isocores.each do |isocore|
          index[isocore].sort_by { |transition| {transition.from_state.id, transition.next_sym.number || 0} }.each do |transition|
            io << "        state #{transition.from_state.id} -- #{transition.next_sym.display_name} --> state #{isocore.id} #{isocore_label(isocore)}\n"
          end
        end
        io << '\n'
      end

      private def lookahead_numbers(isocore : Lrama::State, kernel : Lrama::State::Item)
        isocore.item_lookahead_set[kernel].map { |symbol| symbol.number || raise "Missing lookahead number" }.sort!
      end

      private def report_item_lookahead_differences(io : IO, isocores : Array(Lrama::State), token_names : Hash(Int32, String)) : Nil
        differing = isocores.first.kernels.select do |kernel|
          isocores.map { |isocore| lookahead_numbers(isocore, kernel) }.uniq!.size > 1
        end
        return if differing.empty?
        io << "      Lookahead differences\n"
        differing.each do |kernel|
          io << "        #{kernel.display_name}\n"
          isocores.each do |isocore|
            tokens = lookahead_numbers(isocore, kernel).map { |number| token_names[number] }
            io << "          state #{isocore.id} #{isocore_label(isocore)}: [#{tokens.join(", ")}]\n"
          end
        end
        io << '\n'
      end

      private def report_dominant_contributions(io : IO, isocores : Array(Lrama::State), states : Lrama::States) : Nil
        reported = false
        core = isocores.first.lalr_isocore
        core.annotation_list.each do |entry|
          next unless entry.state.same?(core) || states.includes?(entry.state)
          next if entry.actions.any? { |action| action.is_a?(Lrama::State::Action::Shift) && !states.includes?(action.to_state) }
          contributions = isocores.map { |isocore| entry.dominant_contribution(isocore.item_lookahead_set, isocore.kernels) }
          next if contributions.compact.uniq!.size <= 1
          io << "      Why it split\n" unless reported
          reported = true
          origin = states.includes?(entry.state) ? "LALR state #{entry.state.id}" : "omitted LALR state"
          io << "        token #{entry.token.display_name} (conflict in #{origin})\n"
          isocores.zip(contributions).each do |isocore, contribution|
            io << "          state #{isocore.id} #{isocore_label(isocore)}: #{format_dominant_contribution(contribution)}\n"
          end
        end
        io << '\n' if reported
      end

      private def format_dominant_contribution(contribution : Array(Lrama::State::InadequacyAnnotation::Action)?) : String
        return "no contribution" unless contribution
        return "syntax error" if contribution.empty?
        contribution.map { |action| format_action(action) }.join(", ")
      end

      private def format_action(action : Lrama::State::InadequacyAnnotation::Action) : String
        case action
        when Lrama::State::Action::Shift
          "shift and go to state #{action.to_state.id}"
        when Lrama::State::Action::Reduce
          rule = action.item.rule
          lhs = rule.lhs || raise "Missing reduction LHS"
          "reduce using rule #{rule.id} (#{lhs.display_name})"
        else
          raise "Unsupported IELR action"
        end
      end

      private def isocore_label(isocore : Lrama::State) : String
        isocore.split_state? ? "[IELR split]" : "[LALR core]"
      end
    end
  end
end
