module Lrama
  class Tracer
    class Actions
      def initialize(@io : IO, actions : Bool = false, **_options)
        @actions = actions
      end

      def trace(grammar : Grammar)
        return unless @actions

        @io << "Grammar rules with actions:" << "\n"
        grammar.rules.each { |rule| @io << rule.with_actions << "\n" }
      end
    end
  end
end
