module Lrama
  class State
    class InadequacyAnnotation
      alias Action = State::Action::Shift | State::Action::Reduce

      alias ContributionMatrix = Hash(Action, Bitmap::Bitmap?)

      getter state : State
      getter token : Grammar::Symbol
      getter actions : Array(Action)
      getter contribution_matrix : ContributionMatrix
      getter? lexical : Bool

      def initialize(
        @state : State,
        @token : Grammar::Symbol,
        @actions : Array(Action),
        @contribution_matrix : ContributionMatrix,
        @lexical : Bool = false,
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

      def resolve_conflict(actions : Array(Action))
        shifts = actions.select(State::Action::Shift)
        reduces = actions.select(State::Action::Reduce)

        shifts.each do |shift|
          reduces.each do |reduce|
            sym = shift.next_sym
            shift_prec = sym.precedence
            reduce_prec = reduce.item.rule.precedence

            next unless shift_prec && reduce_prec

            case
            when shift_prec < reduce_prec
              actions.delete(shift)
            when shift_prec > reduce_prec
              actions.delete(reduce)
            else
              case sym.precedence.try(&.type)
              when :precedence
                # unresolved
              when :right
                actions.delete(reduce)
              when :left
                actions.delete(shift)
              when :nonassoc
                actions.delete(shift)
                actions.delete(reduce)
              else
                raise "Unknown precedence type. #{sym}"
              end
            end
          end
        end

        actions
      end
    end
  end
end
