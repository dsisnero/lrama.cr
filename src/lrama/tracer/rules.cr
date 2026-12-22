module Lrama
  class Tracer
    class Rules
      def initialize(@io : IO, rules : Bool = false, only_explicit : Bool = false, **_options)
        @rules = rules
        @only_explicit = only_explicit
      end

      def trace(grammar : Grammar)
        return if !@rules || @only_explicit

        @io << "Grammar rules:" << "\n"
        grammar.rules.each { |rule| @io << rule.display_name << "\n" }
      end
    end
  end
end
