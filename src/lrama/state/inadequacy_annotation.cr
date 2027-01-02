module Lrama
  class State
    class InadequacyAnnotation
      alias Action = State::Action::Shift | State::Action::Reduce

      alias ContributionMatrix = Hash(Action, Bitmap::Bitmap?)

      getter state : State
      getter token : Grammar::Symbol
      getter actions : Array(Action)
      getter contribution_matrix : ContributionMatrix

      def initialize(
        @state : State,
        @token : Grammar::Symbol,
        @actions : Array(Action),
        @contribution_matrix : ContributionMatrix,
      )
      end

      def to_s(io : IO) : Nil
        io << "State: #{state.id}, Token: #{token.name}, Actions: #{actions_to_s}, Contributions: #{contribution_matrix_to_s}"
      end

      private def formatted_action(action : Action) : String
        action.is_a?(State::Action::Shift) ? action.class.name : "#{action.class.name}: (#{action.item})"
      end

      private def actions_to_s : String
        "[" + actions.map { |action| formatted_action(action) }.join(", ") + "]"
      end

      private def contribution_matrix_to_s : String
        "[" + contribution_matrix.map do |action, contributions|
          "#{formatted_action(action)}: #{contributions.nil? ? "always" : Bitmap.to_array(contributions)}"
        end.join(", ") + "]"
      end

      # Positions refer to the containing state's kernels, not the origin state's.
      def contributed?(kernel_index : Int32) : Bool
        @contribution_matrix.any? { |_, contributions| contributions && contributions.includes?(kernel_index) }
      end

      def dominant_contribution(lookaheads : Hash(Item, Array(Grammar::Symbol)), kernels : Array(Item)) : Array(Action)?
        actions = @actions.select do |action|
          contributions = contribution_matrix[action]?
          contributions.nil? || Bitmap.any?(contributions) { |index| lookaheads[kernels[index]].includes?(token) }
        end
        return if actions.empty?

        resolve_conflict(actions)
      end

      def resolve_conflict(actions : Array(Action)) : Array(Action)
        return actions if actions.size < 2

        shift = actions.find { |action| action.is_a?(State::Action::Shift) }.as?(State::Action::Shift)
        reduces = actions.select(State::Action::Reduce)
        return [reduces.min_by { |reduce| reduce.rule.id || raise "Missing rule id" }] of Action unless shift

        shift_prec = shift.next_sym.precedence
        return [shift] of Action unless shift_prec

        resolve_shift_precedence(shift, shift_prec, reduces)
      end

      private def resolve_shift_precedence(shift : State::Action::Shift, shift_prec : Grammar::Precedence, reduces : Array(State::Action::Reduce)) : Array(Action)
        # Resolve reductions in table order; a later winner cannot skip an earlier unresolved rule.
        reduces.sort_by! { |reduce| reduce.rule.id || raise "Missing rule id" }
        first_unresolved : State::Action::Reduce? = nil
        reduces.each do |reduce|
          reduce_prec = reduce.rule.precedence
          unless reduce_prec
            first_unresolved ||= reduce
            next
          end

          return [first_unresolved || reduce] of Action if shift_prec < reduce_prec
          next if shift_prec > reduce_prec

          case shift_prec.type
          when :precedence
            first_unresolved ||= reduce
          when :right
            next
          when :left
            return [first_unresolved || reduce] of Action
          when :nonassoc
            return [] of Action
          else
            raise "Unknown precedence type. #{shift_prec.type}"
          end
        end
        [shift] of Action
      end
    end
  end
end
