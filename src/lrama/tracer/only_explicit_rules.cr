module Lrama
  class Tracer
    class OnlyExplicitRules
      def initialize(@io : IO, only_explicit : Bool = false, **_options)
        @only_explicit = only_explicit
      end

      def trace(grammar : Grammar)
        return unless @only_explicit

        @io << "Grammar rules:" << "\n"
        grammar.rules.each do |rule|
          lhs = rule.lhs || raise "Rule lhs missing"
          @io << rule.display_name_without_action << "\n" unless lhs.first_set.empty?
        end
      end
    end
  end
end
