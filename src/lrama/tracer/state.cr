module Lrama
  class Tracer
    class State
      def initialize(@io : IO, automaton : Bool = false, closure : Bool = false, **_options)
        @state = automaton || closure
      end

      def trace(state : Lrama::State)
        return unless @state

        previous = state.kernels.first.previous_sym || raise "Previous symbol missing"
        @io << "Processing state #{state.id} (reached by #{previous.display_name})" << "\n"
      end

      def trace_list_append(state_count : Int32, state : Lrama::State)
        return unless @state

        previous = state.kernels.first.previous_sym || raise "Previous symbol missing"
        number = previous.number || raise "Previous symbol number missing"
        @io << sprintf("state_list_append (state = %d, symbol = %d (%s))",
          state_count, number, previous.display_name) << "\n"
      end
    end
  end
end
