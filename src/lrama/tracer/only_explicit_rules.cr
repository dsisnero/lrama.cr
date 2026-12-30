module Lrama
  class Tracer
    class OnlyExplicitRules
      def initialize(@io : IO, only_explicit : Bool = false, **_options)
        @only_explicit = only_explicit
      end

      def trace(grammar : Grammar)
        return unless @only_explicit

        # Resolved rule provenance distinguishes generated actions from explicit
        # empty/nonproductive symbols and parameterized names containing '@'.
        midrules = grammar.rules.compact_map { |rule| rule.original_rule ? rule.lhs : nil }.to_set
        @io << "Grammar rules:" << "\n"
        grammar.rules.each do |rule|
          next if rule.original_rule
          lhs = rule.lhs || raise "Rule lhs missing"
          symbols = rule.rhs!.reject { |symbol| midrules.includes?(symbol) }
          rhs = symbols.empty? ? "ε" : symbols.map(&.name).join(" ")
          @io << "#{lhs.name} -> #{rhs}" << "\n"
        end
      end
    end
  end
end
