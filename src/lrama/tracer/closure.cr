module Lrama
  class Tracer
    class Closure
      def initialize(@io : IO, automaton : Bool = false, closure : Bool = false, **_options)
        @closure = automaton || closure
      end

      def trace(state : Lrama::State)
        return unless @closure

        @io << "Closure: input" << "\n"
        state.kernels.each do |item|
          @io << "  #{item.display_rest}" << "\n"
        end
        @io << "\n\n"
        @io << "Closure: output" << "\n"
        state.items.each do |item|
          @io << "  #{item.display_rest}" << "\n"
        end
        @io << "\n\n"
      end
    end
  end
end
